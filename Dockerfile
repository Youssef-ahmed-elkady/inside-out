FROM alpine:3.20
RUN apk add --no-cache bash procps iproute2 coreutils && adduser -D -u 1000 pet && mkdir /data && chown 1000:1000 /data
COPY *.sh /app/
USER 1000
CMD ["bash","/app/guard.sh"]
