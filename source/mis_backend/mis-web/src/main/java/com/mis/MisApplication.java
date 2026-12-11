package com.mis;

import org.mybatis.spring.annotation.MapperScan;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;
import org.springframework.scheduling.annotation.EnableScheduling;

/**
 * 医保结算经办（医保局端）模拟平台启动类。
 */
@SpringBootApplication
@ConfigurationPropertiesScan("com.mis")
@MapperScan("com.mis.**.mapper")
@EnableScheduling
public class MisApplication {

    public static void main(String[] args) {
        SpringApplication.run(MisApplication.class, args);
    }
}
