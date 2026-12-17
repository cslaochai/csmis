package com.mis.insure.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.mis.common.base.PageResult;
import com.mis.common.exception.BusinessException;
import com.mis.insure.dto.PersonQueryDTO;
import com.mis.insure.dto.PersonSaveDTO;
import com.mis.insure.dto.PersonStatusDTO;
import com.mis.domain.entity.MisInsuredPerson;
import com.mis.domain.mapper.MisInsuredPersonMapper;
import com.mis.insure.entity.MisAccountTxn;
import com.mis.insure.mapper.MisAccountTxnMapper;
import com.mis.insure.service.InsuredPersonService;
import com.mis.insure.vo.InsuredPersonStatsVO;
import com.mis.insure.vo.InsuredPersonVO;
import org.springframework.beans.BeanUtils;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.Period;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

@Service
public class InsuredPersonServiceImpl implements InsuredPersonService {

    private final MisInsuredPersonMapper personMapper;
    private final MisAccountTxnMapper txnMapper;

    public InsuredPersonServiceImpl(MisInsuredPersonMapper personMapper, MisAccountTxnMapper txnMapper) {
        this.personMapper = personMapper;
        this.txnMapper = txnMapper;
    }

    @Override
    public InsuredPersonVO query(PersonQueryDTO queryDTO) {
        LambdaQueryWrapper<MisInsuredPerson> wrapper = new LambdaQueryWrapper<>();
        if (queryDTO != null) {
            if (StringUtils.hasText(queryDTO.getIdCard())) {
                wrapper.eq(MisInsuredPerson::getIdCard, queryDTO.getIdCard());
            } else if (StringUtils.hasText(queryDTO.getInsuranceNo())) {
                wrapper.eq(MisInsuredPerson::getInsuranceNo, queryDTO.getInsuranceNo());
            } else if (StringUtils.hasText(queryDTO.getName())) {
                wrapper.eq(MisInsuredPerson::getName, queryDTO.getName());
            }
        }
        wrapper.last("limit 1");
        MisInsuredPerson person = personMapper.selectOne(wrapper);
        return person == null ? null : toVO(person);
    }

    @Override
    public PageResult<InsuredPersonVO> page(String keyword, String insuranceType, String personType,
                                            Integer personStatus, int pageNum, int pageSize) {
        LambdaQueryWrapper<MisInsuredPerson> wrapper = new LambdaQueryWrapper<>();
        if (StringUtils.hasText(keyword)) {
            wrapper.and(w -> w.like(MisInsuredPerson::getName, keyword)
                    .or().like(MisInsuredPerson::getIdCard, keyword)
                    .or().like(MisInsuredPerson::getInsuranceNo, keyword)
                    .or().like(MisInsuredPerson::getPersonNo, keyword)
                    .or().like(MisInsuredPerson::getUnitName, keyword));
        }
        if (StringUtils.hasText(insuranceType)) {
            wrapper.eq(MisInsuredPerson::getInsuranceType, insuranceType);
        }
        if (StringUtils.hasText(personType)) {
            wrapper.eq(MisInsuredPerson::getPersonType, personType);
        }
        if (personStatus != null) {
            wrapper.eq(MisInsuredPerson::getPersonStatus, personStatus);
        }
        // 经办口径：最近有变更的排前面，个账划入/停保一发生就能在第一页看到
        wrapper.orderByDesc(MisInsuredPerson::getUpdateTime).orderByDesc(MisInsuredPerson::getId);
        Page<MisInsuredPerson> page = personMapper.selectPage(new Page<>(pageNum, pageSize), wrapper);
        List<InsuredPersonVO> vos = page.getRecords().stream().map(this::toVO).collect(Collectors.toList());
        return PageResult.of(page.getTotal(), pageNum, pageSize, page.getPages(), vos);
    }

    @Override
    public InsuredPersonStatsVO stats() {
        InsuredPersonStatsVO vo = new InsuredPersonStatsVO();
        vo.setTotal(personMapper.selectCount(null));
        vo.setActive(personMapper.selectCount(new LambdaQueryWrapper<MisInsuredPerson>()
                .eq(MisInsuredPerson::getPersonStatus, 1)));
        vo.setSuspended(Math.max(0, vo.getTotal() - vo.getActive()));
        vo.setEmployee(personMapper.selectCount(new LambdaQueryWrapper<MisInsuredPerson>()
                .eq(MisInsuredPerson::getInsuranceType, "2")));
        vo.setResident(personMapper.selectCount(new LambdaQueryWrapper<MisInsuredPerson>()
                .eq(MisInsuredPerson::getInsuranceType, "3")));
        vo.setBalanceSum(sumColumn(personMapper.selectMaps(new QueryWrapper<MisInsuredPerson>()
                .select("IFNULL(SUM(account_balance),0) AS balance_sum")), "balance_sum"));
        // 本月划入口径只算「缴费划入」，期初个人账户划入是建账补录，不是本月新增基金
        vo.setMonthIn(sumColumn(txnMapper.selectMaps(new QueryWrapper<MisAccountTxn>()
                .select("IFNULL(SUM(amount),0) AS month_in")
                .eq("txn_type", 1)
                .like("reason", "缴费划入")
                .ge("txn_time", LocalDate.now().withDayOfMonth(1).atStartOfDay())), "month_in"));
        return vo;
    }

    private BigDecimal sumColumn(List<Map<String, Object>> rows, String key) {
        if (rows == null || rows.isEmpty()) {
            return BigDecimal.ZERO;
        }
        Object v = rows.get(0).get(key);
        if (v == null) {
            // 部分驱动回传大写下划线列名，兜底取首个非空值
            v = rows.get(0).values().stream().filter(x -> x != null).findFirst().orElse(null);
        }
        return v instanceof Number n ? new BigDecimal(n.toString()) : BigDecimal.ZERO;
    }

    @Override
    public InsuredPersonVO save(PersonSaveDTO saveDTO) {
        MisInsuredPerson exist = personMapper.selectOne(new LambdaQueryWrapper<MisInsuredPerson>()
                .eq(MisInsuredPerson::getIdCard, saveDTO.getIdCard())
                .last("limit 1"));
        if (exist != null) {
            BigDecimal keepBalance = exist.getAccountBalance();
            LocalDate keepInsuredDate = exist.getInsuredDate();
            String keepUnit = exist.getUnitName();
            String keepPersonType = exist.getPersonType();
            BigDecimal keepPayBase = exist.getPayBase();
            Integer keepPayMonths = exist.getPayMonths();
            LocalDate keepBirth = exist.getBirthDate();
            BeanUtils.copyProperties(saveDTO, exist);
            // 个账余额只能由账户交易（划入/划扣/支取）变动，登记与同步接口一律不覆盖，
            // 否则外部系统重复开户时带来的余额会把已经划入的钱冲掉
            exist.setAccountBalance(keepBalance == null ? BigDecimal.ZERO : keepBalance);
            if (exist.getInsuredDate() == null) {
                exist.setInsuredDate(keepInsuredDate);
            }
            // 参保单位、人员类别、缴费基数/月数、出生日期是登记时的档案事实，变更时没带就保留原值
            if (!StringUtils.hasText(exist.getUnitName())) {
                exist.setUnitName(keepUnit);
            }
            if (!StringUtils.hasText(exist.getPersonType())) {
                exist.setPersonType(keepPersonType);
            }
            if (exist.getPayBase() == null) {
                exist.setPayBase(keepPayBase);
            }
            if (exist.getPayMonths() == null) {
                exist.setPayMonths(keepPayMonths);
            }
            if (exist.getBirthDate() == null) {
                exist.setBirthDate(keepBirth);
            }
            exist.setGender(normalizeGender(exist.getGender()));
            fillProfile(exist);
            personMapper.updateById(exist);
            return toVO(exist);
        }
        MisInsuredPerson person = new MisInsuredPerson();
        BeanUtils.copyProperties(saveDTO, person);
        person.setGender(normalizeGender(person.getGender()));
        if (person.getPersonStatus() == null) {
            person.setPersonStatus(1);
        }
        if (person.getAccountBalance() == null) {
            person.setAccountBalance(BigDecimal.ZERO);
        }
        fillProfile(person);
        personMapper.insert(person);
        // 人员编号用主键派生，保证唯一且稳定
        person.setPersonNo("P" + person.getId());
        personMapper.updateById(person);
        // 外部系统（HIS/仿真）开户时带了预置余额，必须留一条期初划入，账才平得上
        if (person.getAccountBalance() != null && person.getAccountBalance().compareTo(BigDecimal.ZERO) > 0) {
            MisAccountTxn txn = new MisAccountTxn();
            txn.setTxnNo("QC" + person.getId());
            txn.setIdCard(person.getIdCard());
            txn.setPersonName(person.getName());
            txn.setTxnType(1);
            txn.setAmount(person.getAccountBalance());
            txn.setBalanceAfter(person.getAccountBalance());
            txn.setTxnTime(LocalDateTime.now());
            txn.setReason("期初个人账户划入");
            txn.setRefNo("OPEN-" + person.getId());
            txn.setStatus(1);
            txn.setCreateTime(LocalDateTime.now());
            txnMapper.insert(txn);
        }
        return toVO(person);
    }

    @Override
    public InsuredPersonVO changeStatus(PersonStatusDTO statusDTO) {
        if (statusDTO.getPersonStatus() == null || (statusDTO.getPersonStatus() != 0 && statusDTO.getPersonStatus() != 1)) {
            throw new BusinessException("参保状态仅支持 1-正常参保 / 0-停保");
        }
        MisInsuredPerson person = personMapper.selectById(statusDTO.getId());
        if (person == null) {
            throw new BusinessException("参保人不存在");
        }
        person.setPersonStatus(statusDTO.getPersonStatus());
        person.setStatusRemark(statusDTO.getRemark());
        // 停保即待遇暂停，恢复即待遇正常
        person.setTreatStatus(statusDTO.getPersonStatus() == 1 ? 1 : 0);
        personMapper.updateById(person);
        return toVO(person);
    }

    /** 档案补全：出生日期、人员类别、参保日期、待遇状态等缺省值 */
    private void fillProfile(MisInsuredPerson person) {
        if (person.getBirthDate() == null) {
            person.setBirthDate(birthOf(person.getIdCard()));
        }
        if (person.getInsuredDate() == null) {
            person.setInsuredDate(LocalDate.now());
        }
        if (!StringUtils.hasText(person.getPersonType())) {
            person.setPersonType(derivePersonType(person));
        }
        if (person.getTreatStatus() == null) {
            person.setTreatStatus(person.getPersonStatus() != null && person.getPersonStatus() == 0 ? 0 : 1);
        }
        if (person.getPayMonths() == null) {
            person.setPayMonths(0);
        }
        // 职工累计缴费月数按「22 岁参加工作、逐年缴到本月」推，居民按年缴费不折月
        if ("2".equals(person.getInsuranceType()) && person.getPayMonths() == 0) {
            int age = ageOf(person.getBirthDate(), person.getIdCard());
            person.setPayMonths(age > 22 ? Math.min((age - 22) * 12, 480) : 0);
        }
        if (person.getPayBase() == null || (!"2".equals(person.getInsuranceType())
                && person.getPayBase().compareTo(BigDecimal.ZERO) == 0)) {
            person.setPayBase(defaultPayBase(person));
        }
        // 参保单位：申报方没带单位时按人员类别落到模拟单位/学校/社区，参保人列表里不留空
        if (!StringUtils.hasText(person.getUnitName())) {
            person.setUnitName(defaultUnit(person));
        }
        if (!StringUtils.hasText(person.getRegion())) {
            person.setRegion("长沙市");
        }
    }

    /** 职工按缴费基数区间取一档，居民无缴费基数 */
    private BigDecimal defaultPayBase(MisInsuredPerson person) {
        if (!"2".equals(person.getInsuranceType())) {
            return BigDecimal.ZERO;
        }
        long seed = Math.abs(seedOf(person)) % 13;
        return BigDecimal.valueOf(5800 + seed * 400);
    }

    /** 用身份证散列做稳定种子：同一个人每次算出来的单位/基数一致，又不会按主键扎堆 */
    private int seedOf(MisInsuredPerson person) {
        String key = person.getIdCard() != null ? person.getIdCard() : String.valueOf(person.getId());
        return key.hashCode();
    }

    /** 参保单位兜底：职工落用人单位，居民落学校/幼儿园/社区 */
    private String defaultUnit(MisInsuredPerson person) {
        String[] employers = {"长沙麓康医疗科技有限公司", "湖南湘江智能装备有限公司", "长沙城投建设集团有限公司",
                "湖南中联重科股份有限公司", "长沙银行股份有限公司", "湖南广播影视集团有限公司",
                "长沙市轨道交通集团有限公司", "湖南大学", "中南大学湘雅医院", "长沙市第一中学"};
        String[] schools = {"长沙市雅礼中学", "湖南师范大学附属中学", "长沙市明德中学", "长沙市长郡中学"};
        String[] kindergartens = {"岳麓区第一幼儿园", "芙蓉区实验幼儿园", "雨花区机关幼儿园"};
        String[] communities = {"岳麓区麓谷社区", "雨花区侯家塘社区", "芙蓉区五里牌社区", "天心区坡子街社区"};
        int idx = Math.abs(seedOf(person));
        if ("2".equals(person.getInsuranceType())) {
            return employers[idx % employers.length];
        }
        if ("33".equals(person.getPersonType())) {
            return kindergartens[idx % kindergartens.length];
        }
        if ("32".equals(person.getPersonType())) {
            return schools[idx % schools.length];
        }
        return communities[idx % communities.length];
    }

    /** 人员类别：职工按年龄分在职/退休，居民按年龄分成年/学生/儿童 */
    private String derivePersonType(MisInsuredPerson person) {
        int age = ageOf(person.getBirthDate(), person.getIdCard());
        if ("2".equals(person.getInsuranceType())) {
            return age >= 60 ? "12" : "11";
        }
        if (age < 7) {
            return "33";
        }
        return age < 23 ? "32" : "31";
    }

    private int ageOf(LocalDate birth, String idCard) {
        LocalDate b = birth != null ? birth : birthOf(idCard);
        return b == null ? 0 : Math.max(0, Period.between(b, LocalDate.now()).getYears());
    }

    /** 从 18 位身份证取出生日期，非法时返回 null */
    private LocalDate birthOf(String idCard) {
        if (idCard == null || idCard.length() != 18) {
            return null;
        }
        try {
            return LocalDate.of(Integer.parseInt(idCard.substring(6, 10)),
                    Integer.parseInt(idCard.substring(10, 12)),
                    Integer.parseInt(idCard.substring(12, 14)));
        } catch (RuntimeException e) {
            return null;
        }
    }

    private InsuredPersonVO toVO(MisInsuredPerson person) {
        InsuredPersonVO vo = new InsuredPersonVO();
        BeanUtils.copyProperties(person, vo);
        vo.setAge(ageOf(person.getBirthDate(), person.getIdCard()));
        if (vo.getUpdateTime() == null) {
            vo.setUpdateTime(person.getCreateTime());
        }
        return vo;
    }

    /** 性别口径与 HIS 对齐：1-男 2-女 9-未知；兼容历史数据传入的“男/女/未知” */
    private String normalizeGender(String gender) {
        if (!StringUtils.hasText(gender)) {
            return gender;
        }
        String g = gender.trim();
        if ("男".equals(g) || "1".equals(g)) {
            return "1";
        }
        if ("女".equals(g) || "2".equals(g)) {
            return "2";
        }
        if ("未知".equals(g) || "9".equals(g)) {
            return "9";
        }
        return g;
    }
}
