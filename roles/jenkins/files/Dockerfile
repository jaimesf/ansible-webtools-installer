ARG JENKINS_BASE_IMAGE=jenkins/jenkins:lts-jdk21
FROM ${JENKINS_BASE_IMAGE}
USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends build-essential ansible \
 && rm -rf /var/lib/apt/lists/*
USER jenkins
