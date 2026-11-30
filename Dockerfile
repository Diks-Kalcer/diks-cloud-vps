ARG BASE_IMAGE=ubuntu:22.04
FROM ${BASE_IMAGE}
ARG BASE_IMAGE
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y openssh-server curl git nano sudo ca-certificates procps hostname figlet toilet neofetch lolcat python3 python3-pip unzip wget \
 && curl -fsSL https://deb.nodesource.com/setup_20.x | bash - \
 && apt-get install -y nodejs \
 && mkdir -p /run/sshd /app && rm -rf /var/lib/apt/lists/*
RUN sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config
COPY banner.sh /usr/local/bin/vps
COPY run-app.sh /usr/local/bin/run-app
RUN chmod +x /usr/local/bin/vps /usr/local/bin/run-app \
 && echo '[ -t 1 ] && /usr/local/bin/vps' > /etc/profile.d/banner.sh \
 && touch /root/.hushlogin
EXPOSE 22
CMD ["/bin/bash","-c","echo root:$ROOT_PASSWORD | chpasswd && (nohup /usr/local/bin/run-app >/dev/null 2>&1 &) && exec /usr/sbin/sshd -D -e"]
