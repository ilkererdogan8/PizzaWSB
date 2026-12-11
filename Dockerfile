# (1) Lightweight Python 3.11 base image
FROM python:3.11-slim
# (2) Working directory inside the container
WORKDIR /app
# (3) Copy the dependency list first (better layer caching)
COPY requirements.txt .
# (4) Install Python packages without keeping the pip cache
RUN pip install --no-cache-dir -r requirements.txt
# (5) Copy the application source code (.dockerignore excludes .venv, .env, __pycache__ ...)
COPY . .
# (6) The Flask app listens on port 5000
EXPOSE 5000
# (7) Default command that starts the application
CMD ["python", "app.py"]
