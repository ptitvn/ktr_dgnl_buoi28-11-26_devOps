# Giai đoạn 1: Build ứng dụng với Gradle và JDK 17
FROM eclipse-temurin:17-jdk-alpine AS build
WORKDIR /src

COPY gradlew ./
COPY gradle ./gradle
COPY build.gradle settings.gradle ./
RUN chmod +x gradlew && ./gradlew dependencies --no-daemon || true

COPY src ./src
RUN ./gradlew bootJar -x test --no-daemon

# Giai đoạn 2: Chạy ứng dụng chỉ với JRE 17 và user thường
FROM eclipse-temurin:17-jre-alpine
WORKDIR /app

RUN addgroup -S appgroup && adduser -S appuser -G appgroup

COPY --from=build /src/build/libs/shoplite.jar /app/shoplite.jar
RUN chown -R appuser:appgroup /app

USER appuser

ARG APP_VERSION=dev
ENV APP_VERSION=${APP_VERSION}

EXPOSE 8080
ENTRYPOINT ["java", "-jar", "/app/shoplite.jar"]
