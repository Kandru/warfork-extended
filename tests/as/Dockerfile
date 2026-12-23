FROM alpine:3.20

RUN apk add --no-cache build-base ca-certificates cmake python3

WORKDIR /src
COPY CMakeLists.txt ./
COPY host ./host
RUN cmake -S . -B /build -DCMAKE_BUILD_TYPE=Release \
    && cmake --build /build --parallel \
    && cp /build/we-as-runner /usr/local/bin/we-as-runner

WORKDIR /workspace
