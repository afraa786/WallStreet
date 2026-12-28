package com.alpharedge.exception;

import jakarta.validation.ConstraintViolationException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.MissingRequestHeaderException;
import org.springframework.web.bind.MissingServletRequestParameterException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.http.converter.HttpMessageNotReadableException;

import java.time.Instant;

@Slf4j
@RestControllerAdvice
public class GlobalExceptionHandler {

    @ExceptionHandler({StockNotFoundException.class, PortfolioNotFoundException.class,
            AlertNotFoundException.class, TradeNotFoundException.class})
    public ProblemDetail notFound(RuntimeException ex) {
        return problem(HttpStatus.NOT_FOUND, "Not Found", ex.getMessage());
    }

    @ExceptionHandler(UnauthorizedException.class)
    public ProblemDetail forbidden(UnauthorizedException ex) {
        return problem(HttpStatus.FORBIDDEN, "Forbidden", ex.getMessage());
    }

    @ExceptionHandler(RateLimitException.class)
    public ProblemDetail rateLimited(RateLimitException ex) {
        return problem(HttpStatus.TOO_MANY_REQUESTS, "Rate Limited", ex.getMessage());
    }

    @ExceptionHandler(MarketDataException.class)
    public ProblemDetail marketData(MarketDataException ex) {
        log.warn("Market data error: {}", ex.getMessage());
        return problem(HttpStatus.BAD_GATEWAY, "Market Data Unavailable",
                "Market data is unavailable right now. Please try again shortly.");
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ProblemDetail invalidBody(MethodArgumentNotValidException ex) {
        ProblemDetail p = problem(HttpStatus.BAD_REQUEST, "Validation Error", "Some fields are invalid");
        java.util.Map<String, String> errors = new java.util.LinkedHashMap<>();
        ex.getBindingResult().getFieldErrors().forEach(e -> errors.putIfAbsent(e.getField(), e.getDefaultMessage()));
        p.setProperty("errors", errors);
        return p;
    }

    @ExceptionHandler({ConstraintViolationException.class, IllegalArgumentException.class,
            MissingServletRequestParameterException.class, MissingRequestHeaderException.class,
            HttpMessageNotReadableException.class})
    public ProblemDetail badRequest(Exception ex) {
        String detail = ex instanceof HttpMessageNotReadableException ? "Request body could not be read" : ex.getMessage();
        return problem(HttpStatus.BAD_REQUEST, "Bad Request", detail);
    }

    @ExceptionHandler(Exception.class)
    public ProblemDetail unexpected(Exception ex) {
        log.error("Unexpected error", ex);
        return problem(HttpStatus.INTERNAL_SERVER_ERROR, "Internal Server Error", "An unexpected error occurred");
    }

    private static ProblemDetail problem(HttpStatus status, String title, String detail) {
        ProblemDetail p = ProblemDetail.forStatusAndDetail(status, detail);
        p.setTitle(title);
        p.setProperty("timestamp", Instant.now());
        return p;
    }
}
