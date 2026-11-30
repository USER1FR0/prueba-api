package com.proyecto.servicios.config;

import com.zaxxer.hikari.HikariConfig;
import com.zaxxer.hikari.HikariDataSource;
import jakarta.persistence.EntityManagerFactory;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.DependsOn;
import org.springframework.core.env.Environment;
import org.springframework.data.jpa.repository.config.EnableJpaRepositories;
import org.springframework.orm.jpa.JpaTransactionManager;
import org.springframework.orm.jpa.LocalContainerEntityManagerFactoryBean;
import org.springframework.orm.jpa.vendor.HibernateJpaVendorAdapter;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.annotation.EnableTransactionManagement;

import javax.sql.DataSource;
import java.util.HashMap;
import java.util.Map;


@Slf4j
@Configuration
@EnableTransactionManagement
@EnableJpaRepositories(
        basePackages = {
                "com.proyecto.servicios.repositories.sf",
                "com.proyecto.servicios.repositories.gestopago",
                "com.proyecto.servicios.repositories.onboarding",
                "com.proyecto.servicios.repositories.auth",
                "com.proyecto.servicios.repositories.transaccion"
        },
        transactionManagerRef = "sfTransactionManager",
        entityManagerFactoryRef = "sfEntityManagerFactory"
)
public class ConfigDB {
    @Autowired
    private Environment env;

    @Bean(name="sfDatasource")
    public DataSource sfDatasource(){
        HikariConfig config=new HikariConfig();
        try{
            config.setJdbcUrl(env.getProperty("spring.datasource.url"));
            config.setPassword(env.getProperty("spring.datasource.password"));
            config.setUsername(env.getProperty("spring.datasource.username"));
            config.setMaximumPoolSize(10);
            config.setMinimumIdle(1);
            // Neon (serverless) cierra conexiones ociosas y hace "cold start" de varios segundos.
            config.setConnectionTimeout(30000);          // espera hasta 30s por una conexion (cold start)
            config.setMaxLifetime(180000);               // recicla antes del idle-timeout de Neon (~5 min)
            config.setKeepaliveTime(30000);              // pinguea conexiones ociosas y descarta las muertas
            config.setIdleTimeout(60000);
            config.setValidationTimeout(5000);
            // Sin connectionTestQuery: Hikari usa Connection.isValid() (JDBC4), que valida al prestar
            // y detecta "connection has been closed" antes de entregarla.
            config.setInitializationFailTimeout(-1);     // no tumbar el arranque si Neon esta frio
            config.setPoolName("sfDatasource");

        }catch (Exception e){
            log.error("Ha ocurrido un error en la conexcion a base de datos, a causa de:",e);
            return null;
        }
        return new HikariDataSource(config);
    }

    @Bean(name="sfEntityManagerFactory")
    @DependsOn("flyway")
    public LocalContainerEntityManagerFactoryBean sfEntityManagerFactory(){
        LocalContainerEntityManagerFactoryBean em= new LocalContainerEntityManagerFactoryBean();
        try{
          em.setDataSource(sfDatasource());
          em.setPackagesToScan(
                  "com.proyecto.servicios.entity.sf",
                  "com.proyecto.servicios.entity.gestopago",
                  "com.proyecto.servicios.entity.onboarding",
                  "com.proyecto.servicios.entity.auth",
                  "com.proyecto.servicios.entity.transaccion"
          );
          em.setPersistenceUnitName("sfDatasource");
            HibernateJpaVendorAdapter vendorAdapter = new HibernateJpaVendorAdapter();
            em.setJpaVendorAdapter(vendorAdapter);
          Map<String, Object> properties=new HashMap<>();
          properties.put("hibernate.hbm2ddl.auto", "none");
            properties.put("hibernate.show-sql", false);
            properties.put("hibernate.dialect", "org.hibernate.dialect.PostgreSQLDialect");
            properties.put("jakarta.persistence.query.timeout", 600000);
            em.setJpaPropertyMap(properties);


        } catch (Exception e) {
            log.error("Ha ocurrido un error en la conexion a base de datos, a causa de:",e);
            return null;

        }
        return em;
    }
 @Bean(name="sfTransactionManager")
 public PlatformTransactionManager sfTransactionManager(@Qualifier("sfEntityManagerFactory") EntityManagerFactory sfEntityManagerFactory){
        return new JpaTransactionManager(sfEntityManagerFactory);

 }

}
