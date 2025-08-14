ARG ARCH=
FROM ${ARCH}alpine:3.22

WORKDIR /opt

# Install packages
RUN apk --no-cache add \
  php84 \
  php84-fpm \
  php84-opcache \
  php84-pecl-apcu \
  php84-mysqli \
  php84-pdo \
  php84-pdo_mysql \
  php84-pgsql \
  php84-pecl-redis \
  php84-json \
  php84-openssl \
  php84-curl \
  php84-zlib \
  php84-soap \
  php84-xml \
  php84-fileinfo \
  php84-phar \
  php84-intl \
  php84-dom \
  php84-xmlreader \
  php84-ctype \
  php84-session \
  php84-iconv \
  php84-tokenizer \
  php84-zip \
  php84-simplexml \
  php84-mbstring \
  php84-pecl-imagick \
  php84-gd \
  nginx \
  runit \
  curl \
  python3 \
  ssmtp \
  openjdk8-jre \
  ghostscript \
  # Build pdftk-java
  && apk add --virtual .build-deps \
  git \
  gradle \
  openjdk8 \
  && git clone -q \
  --config advice.detachedHead=false \
  --branch v3.3.3 \
  --depth 1 \
  https://gitlab.com/pdftk-java/pdftk \
  && gradle --no-daemon --parallel --quiet --no-build-cache \
  -p pdftk shadowJar \
  && mv pdftk/build/libs/pdftk-all.jar ./ \
  && apk del .build-deps \
  && rm -rf \
  /root/.gradle \
  pdftk \
  /var/cache/apk/* \
  # Bring in gettext so we can get `envsubst`, then throw
  # the rest away. To do this, we need to install `gettext`
  # then move `envsubst` out of the way so `gettext` can
  # be deleted completely, then move `envsubst` back.
  && apk add --no-cache --virtual .gettext gettext \
  && mv /usr/bin/envsubst /tmp/ \
  && runDeps="$( \
  scanelf --needed --nobanner /tmp/envsubst \
  | awk '{ gsub(/,/, "\nso:", $2); print "so:" $2 }' \
  | sort -u \
  | xargs -r apk info --installed \
  | sort -u \
  )" \
  && apk add --no-cache $runDeps \
  && apk del .gettext \
  && mv /tmp/envsubst /usr/local/bin/ \
  # Remove alpine cache
  && rm -rf /var/cache/apk/* \
  # Remove default server definition
  && rm /etc/nginx/http.d/default.conf \
  # Make sure files/folders needed by the processes are accessable when they run under the nobody user
  && chown -R nobody:nobody /run \
  && chown -R nobody:nobody /var/lib/nginx \
  && chown -R nobody:nobody /var/log/nginx \
  && ln -s /usr/bin/php /usr/bin/php84


# Add configuration files
COPY --chown=nobody rootfs/ /

# Switch to use a non-root user from here on
USER nobody

# Add application
WORKDIR /var/www/html

# Expose the port nginx is reachable on
EXPOSE 8080

# Let runit start nginx & php-fpm
CMD [ "/bin/docker-entrypoint.sh" ]

ENV client_max_body_size=2M \
  fastcgi_read_timeout=60 \
  send_timeout=60 \
  clear_env=no \
  allow_url_fopen=On \
  allow_url_include=Off \
  display_errors=Off \
  file_uploads=On \
  max_execution_time=0 \
  max_input_time=-1 \
  max_input_vars=1000 \
  memory_limit=128M \
  post_max_size=8M \
  upload_max_filesize=2M \
  zlib_output_compression=On
