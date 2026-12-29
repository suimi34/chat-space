FROM ruby:2.7.8

ENV ROOT="/chat-space"
ENV LANG=C.UTF-8
ENV TZ=Asia/Tokyo
ENV RAILS_ENV=development

# Debian 11 (bullseye) is EOL and its security packages were moved to archive.debian.org
RUN sed -i 's|http://deb.debian.org|http://archive.debian.org|g' /etc/apt/sources.list

RUN curl -fsSL https://deb.nodesource.com/setup_18.x | bash -

RUN wget --quiet -O - /tmp/pubkey.gpg https://dl.yarnpkg.com/debian/pubkey.gpg | apt-key add - && \
    echo 'deb http://dl.yarnpkg.com/debian/ stable main' > /etc/apt/sources.list.d/yarn.list
RUN set -x && apt-get update -y -qq && apt-get install -yq yarn default-mysql-client

WORKDIR ${ROOT}

COPY Gemfile Gemfile.lock ${ROOT}
RUN gem install bundler -v 2.3.27 && bundle install
COPY . ${ROOT}

EXPOSE 3000

# Start the main process.
CMD ["rails", "server", "-b", "0.0.0.0"]
