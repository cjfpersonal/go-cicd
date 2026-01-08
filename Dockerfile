# -----------------------------
# Stage 1: Build (multi-arch)
# -----------------------------
FROM --platform=$BUILDPLATFORM golang:1.23.5-bullseye AS builder

# 安装必要工具
RUN apt-get update && apt-get install -y git ca-certificates && rm -rf /var/lib/apt/lists/*

# 设置工作目录
WORKDIR /workspace

# 复制 go.mod 和 go.sum
COPY go.mod go.sum ./

# 下载依赖
RUN go mod download

# 复制源码，如果目录为空，自动创建占位文件
COPY main.go ./ 

# 确保 api/ 和 controllers/ 即使空也存在
RUN mkdir -p api controllers
RUN [ -f api/.gitkeep ] || touch api/.gitkeep
RUN [ -f controllers/.gitkeep ] || touch controllers/.gitkeep

COPY api/ ./api/
COPY controllers/ ./controllers/

# 设置编译目标（Linux 多架构）
ARG TARGETOS=linux
ARG TARGETARCH=amd64
RUN CGO_ENABLED=0 GOOS=$TARGETOS GOARCH=$TARGETARCH go build -o manager main.go

# -----------------------------
# Stage 2: Runtime
# -----------------------------
FROM alpine:3.18 AS runtime

# 创建非 root 用户
RUN addgroup -S app && adduser -S app -G app
USER app

WORKDIR /workspace

# 拷贝可执行文件
COPY --from=builder /workspace/manager .

# 设置入口
ENTRYPOINT ["/workspace/manager"]
