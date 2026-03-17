# Bank of Hodlers Backend Docker file
# Maintainer OpsMonkey.io

#FROM 984327465504.dkr.ecr.us-east-1.amazonaws.com/backend-baseimage:latest
FROM node:20.19.3

# Increase open file and socket limit
RUN ulimit -S 655360
RUN echo "session required pam_limits.so" >> /etc/pam.d/common-session
RUN echo "root soft  nofile 100000" >> /etc/security/limits.conf
RUN echo "root hard  nofile 1000000" >> /etc/security/limits.conf

# Directory creations
RUN mkdir -p /opt/boh_backend/

# Work Directory
WORKDIR /opt/boh_backend/

# Copy code to work directory
COPY code/ /opt/boh_backend/

# Copy pm2 config to code directory
COPY vauld-bank-backend/config/worker.js /opt/boh_backend/
COPY vauld-bank-backend/config/process.yml /opt/boh_backend/
COPY vauld-bank-backend/config/cronenabled.yml /opt/boh_backend/
COPY vauld-bank-backend/config/processws.yml /opt/boh_backend/
COPY vauld-bank-backend/config/datareceiver.yml /opt/boh_backend/

#RUN npm install pm2 -g
RUN npm install pm2@latest -g
#PM2 Log Rotation
RUN pm2 install pm2-logrotate@2.6.0
RUN pm2 set pm2-logrotate:retain 5
RUN pm2 set pm2-logrotate:dateFormat YYYY-MM-DD_HH-mm-ss
RUN pm2 set pm2-logrotate:max_size 250M
RUN pm2 set pm2-logrotate:rotateInterval 0 */12 * * *

# Install packages
RUN npm install

EXPOSE 3000
EXPOSE 7000
EXPOSE 8080

# Run Container
#CMD ["pm2-runtime", "process.yml", "--no-autorestart", "--max-memory-restart 6000M", "--only", "APP"]
# CMD ["pm2-runtime", "process.yml", "--max-memory-restart 6000M", "--only", "APP"]