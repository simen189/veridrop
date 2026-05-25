# ============================================================
# VeriDrop — Fly.io 部署用 Dockerfile
# 项目: https://github.com/canarybyte/veridrop
# ============================================================

FROM python:3.11-slim

# 不缓冲 Python 输出，便于日志收集
ENV PYTHONUNBUFFERED=1

WORKDIR /app

# 创建非 root 用户
RUN groupadd --system veridrop \
    && useradd --system --gid veridrop --create-home veridrop

# 创建软链接：/opt/veridrop -> /app，兼容代码中硬编码的 /opt/veridrop 路径
RUN mkdir -p /opt && ln -s /app /opt/veridrop

# 先复制所有构建所需的文件
COPY pyproject.toml README.md LICENSE ./
COPY src/ ./src/

# 安装依赖（包含 web 额外依赖）
RUN pip install --no-cache-dir --upgrade pip \
    && pip install --no-cache-dir -e ".[web]"

# 复制其余项目文件
COPY web/            ./web/
COPY data/baselines/ ./data/baselines/

# 设置目录权限给非 root 用户
RUN chown -R veridrop:veridrop /app

# 切换到非 root 用户
USER veridrop

# 暴露 FastAPI 服务端口
EXPOSE 8000

# 启动 Uvicorn（与 veridrop.service 保持一致的参数）
CMD ["uvicorn", "web.server:app", \
     "--host", "0.0.0.0", \
     "--port", "8000", \
     "--workers", "1", \
     "--proxy-headers", \
     "--forwarded-allow-ips", "*"]
