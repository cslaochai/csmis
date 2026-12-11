/**
 * 性别码值 —— 与 HIS 主系统同一口径，不要在本系统另立一套
 *
 * HIS 侧口径（cslk/source/back_end/his-core-common/.../SysGenderEnum.java、
 * front/src/lib/patientGender.js）：**1-男 2-女 9-未知**，字典 sys_gender，
 * 9 取 GB/T 2261.1「未说明」档位。
 *
 * 为什么要收口成函数：二元写法（gender === 1 ? '男' : '女'）会把 0、null 之类
 * 的异常码值统统渲染成「女」，等于替参保人编一个性别，后续性别专属的待遇
 * 判断（妇科项目、生育津贴）就会被带偏。
 */

/** 新增 / 变更时的下拉选项（value 用字符串，与库表 varchar 一致） */
export const GENDER_OPTIONS = [
  { label: '男', value: '1' },
  { label: '女', value: '2' },
  { label: '未知', value: '9' },
]

/**
 * 码值 → 文案：1→男 2→女 9→未知；其它脏码值显示「未知(n)」让它暴露
 * @param {string|number|null|undefined} g
 */
export function genderText(g) {
  if (g === null || g === undefined || g === '') return ''
  const n = Number(g)
  if (n === 1) return '男'
  if (n === 2) return '女'
  if (n === 9) return '未知'
  return `未知(${g})`
}

/**
 * 任意入参（码值 / 中文）→ 标准码值字符串，用于表单回填
 * @param {string|number|null|undefined} g
 */
export function genderCode(g) {
  if (g === null || g === undefined || g === '') return ''
  const n = Number(g)
  if (n === 1 || n === 2 || n === 9) return String(n)
  if (g === '男') return '1'
  if (g === '女') return '2'
  if (g === '未知') return '9'
  return ''
}
