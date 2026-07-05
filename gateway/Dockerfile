FROM maven:3.8.8-eclipse-temurin-8 AS builder
WORKDIR /build
COPY pom.xml .
RUN --mount=type=cache,target=/root/.m2 \
    mvn dependency:go-offline
COPY src ./src
RUN --mount=type=cache,target=/root/.m2 \
    mvn clean package -DskipTests


FROM eclipse-temurin:8-jre
ENV SPRING_OUTPUT_ANSI_ENABLED=ALWAYS \
    APP_SLEEP=0 \
    JAVA_OPTS="" \
    RUN_ARGS="" \
    SPRING_PROFILES_ACTIVE=docker
VOLUME /tmp
RUN useradd -m admin
WORKDIR /home/admin
COPY entrypoint.sh .
RUN chmod 755 entrypoint.sh && chown admin:admin entrypoint.sh
COPY --from=builder /build/target/app.jar app.jar
USER admin
ENTRYPOINT ["./entrypoint.sh"]
EXPOSE 4000

