FROM ruby:4.0-slim@sha256:ccc3afdcf3fdf474e7faea6b82ee071e5744c1c045bbf126cc9ecd407f8ce0df
ADD --checksum=sha256:beb4a15fc474defed24a3bda4ffd88a490d517c9e4e6118c3edce59e45864131 https://rubygems.org/gems/webrick-1.9.2.gem /tmp/webrick-1.9.2.gem
RUN gem install --local /tmp/webrick-1.9.2.gem --no-document
WORKDIR /book
USER nobody
CMD ["ruby","server.rb"]
