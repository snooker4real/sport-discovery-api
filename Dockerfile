# Sport Discovery API — build Gradle multi-étapes avec couche de dépendances
# cachée, runtime JRE Alpine non-root, bases épinglées par digest.
FROM gradle:9-jdk17@sha256:aa1e3bfefad26736c02d5d359647a931558a7442077be97caa4b523b16d80adc AS build
WORKDIR /app

# Fichiers de build d'abord : téléchargement des dépendances mis en cache
# tant que build.gradle.kts / settings.gradle.kts ne changent pas.
COPY --chmod=644 build.gradle.kts settings.gradle.kts gradlew gradlew.bat ./
COPY gradle ./gradle
RUN --mount=type=cache,target=/home/gradle/.gradle \
    gradle dependencies --no-daemon -q || true

COPY src ./src
RUN --mount=type=cache,target=/home/gradle/.gradle \
    gradle bootJar --no-daemon

FROM eclipse-temurin:25-jre-alpine@sha256:69c2a26e9894016e274c880fa542956d005b3755f84db765145185e87405bd89
WORKDIR /app
COPY --from=build /app/build/libs/*.jar /app.jar
RUN addgroup -S app && adduser -S app -G app && chown app:app /app.jar
EXPOSE 8080
USER app
HEALTHCHECK --interval=15s --timeout=4s --start-period=45s --retries=5 \
    CMD ["wget", "-q", "-O", "/dev/null", "-T", "3", "http://127.0.0.1:8080/actuator/health"]
ENTRYPOINT ["java", "-jar", "/app.jar"]
