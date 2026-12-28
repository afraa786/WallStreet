package com.alpharedge.config;

import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Info;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class OpenApiConfig {

    @Bean
    public OpenAPI customOpenAPI() {
        return new OpenAPI()
                .info(new Info()
                        .title("WallStreet API")
                        .description("Indian stock market: NSE and BSE prices, technical signals, "
                                + "portfolios, price alerts and capital gains tax on listed shares.")
                        .version("2.0.0"));
    }
}
