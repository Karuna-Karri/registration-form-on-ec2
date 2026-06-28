# Registration Application

A full-stack registration application built with **React.js** (Frontend), **Python Flask** (Backend), and **MySQL** (Database). Can be run locally or using **Docker** for containerized deployment.

## 📋 Features

- User registration form with validation
- **View all registered users in a table**
- Responsive and modern UI
- Secure password handling
- Email validation
- Duplicate email prevention
- RESTful API endpoints
- CORS enabled for cross-origin requests
- Environment variable configuration
- Database persistence with MySQL
- Docker support for easy deployment
- Docker Compose for orchestration

## 🏗️ Project Structure

```
registration-app/
├── frontend/                 # React Application
│   ├── public/
│   │   └── index.html
│   ├── src/
│   │   ├── components/
│   │   │   ├── RegistrationForm.js
│   │   │   └── RegistrationForm.css
│   │   ├── App.js
│   │   ├── App.css
│   │   └── index.js
│   ├── Dockerfile            # Frontend Docker image
│   ├── .dockerignore         # Docker build ignore rules
│   ├── package.json
│   └── .env.example
├── backend/                  # Python Flask Application
│   ├── Dockerfile            # Backend Docker image
│   ├── .dockerignore         # Docker build ignore rules
│   ├── app.py
│   ├── requirements.txt
│   ├── database.sql
│   └── .env.example
├── docker-compose.yml        # Docker Compose orchestration
├── .env.example              # Environment template for Docker
├── README.md
└── .gitignore
```

## 🐳 Docker Deployment Guide

This project has been containerized with Docker for easy local deployment and production readiness. The application uses Docker Compose to orchestrate the frontend, backend, and database services.

### Commands Used

#### Building Docker Images

```bash
# Build backend image
docker build -t registration-backend ./backend

# Build frontend image  
docker build -t registration-frontend ./frontend

# Build all services with Docker Compose
docker-compose build

# Build with no cache (useful for debugging dependency issues)
docker-compose build --no-cache
```

#### Running Containers

```bash
# Start all services with Docker Compose
docker-compose up -d

# Start and view logs in real-time
docker-compose up

# Stop all services
docker-compose down

# Remove containers and volumes
docker-compose down -v

# View logs from all services
docker-compose logs -f

# View logs from specific service
docker-compose logs -f backend
docker-compose logs -f frontend
```

#### Container Management

```bash
# List running containers
docker-compose ps

# Start a stopped service
docker-compose start backend

# Stop a running service
docker-compose stop frontend

# Restart services
docker-compose restart

# Execute command in running container
docker-compose exec backend python app.py

# Remove all containers, networks, and images
docker-compose down --rmi all
```

### Browser Verification

- **Frontend URL**: `http://localhost:3000`
- **Backend Health Check**: `http://localhost:5000/`
- **API Endpoint**: `http://localhost:5000/api/register` (POST)
- **View Users**: `http://localhost:5000/api/users` (GET)

### Dockerfile Content

#### Backend Dockerfile (`backend/Dockerfile`)

```dockerfile
FROM python:3.9-slim

WORKDIR /app

# Install system dependencies for MySQL client and build tools
RUN apt-get update && apt-get install -y \
    default-libmysqlclient-dev \
    pkg-config \
    build-essential \
    gcc \
    g++ \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements
COPY requirements.txt .

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY . .

# Expose port
EXPOSE 5000

# Run the application
CMD ["python", "app.py"]
```

**Key Points:**
- Uses Python 3.9-slim for minimal image size
- Installs MySQL client libraries before Python dependencies
- Runs Flask application on port 5000
- Copies application code last to leverage Docker layer caching

#### Frontend Dockerfile (`frontend/Dockerfile`)

```dockerfile
# Build stage
FROM node:18-alpine AS builder

WORKDIR /app

# Copy package files
COPY package*.json ./

# Install dependencies
RUN npm ci --only=production || npm install

# Copy source code
COPY . .

# Build the React app
RUN npm run build

# Production stage
FROM node:18-alpine

WORKDIR /app

# Install serve to run the production build
RUN npm install -g serve

# Copy built app from builder stage
COPY --from=builder /app/build ./build

# Copy entry point script
COPY docker-entrypoint.sh /app/docker-entrypoint.sh
RUN chmod +x /app/docker-entrypoint.sh

# Expose port
EXPOSE 3000

# Start the app with entry point that injects API URL
ENTRYPOINT ["/app/docker-entrypoint.sh"]
```

**Key Points:**
- Multi-stage build reduces final image size
- Uses Alpine Linux for minimal footprint
- Production build optimized with `serve` package
- Entry point script injects backend API URL at runtime

#### Docker Compose Configuration (`docker-compose.yml`)

```yaml
version: '3.8'

services:
  backend:
    build:
      context: ./backend
      dockerfile: Dockerfile
    container_name: registration_backend
    restart: always
    environment:
      MYSQL_HOST: ${MYSQL_HOST}
      MYSQL_USER: ${MYSQL_USER}
      MYSQL_PASSWORD: ${MYSQL_PASSWORD}
      MYSQL_DB: ${MYSQL_DB}
      MYSQL_PORT: ${MYSQL_PORT:-3306}
      FLASK_ENV: ${FLASK_ENV:-production}
      FLASK_DEBUG: ${FLASK_DEBUG:-False}
    ports:
      - "5000:5000"
    networks:
      - registration_network
    command: python app.py
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:5000/"]
      interval: 10s
      timeout: 5s
      retries: 5

  frontend:
    build:
      context: ./frontend
      dockerfile: Dockerfile
    container_name: registration_frontend
    restart: always
    ports:
      - "3000:3000"
    depends_on:
      - backend
    networks:
      - registration_network
    environment:
      REACT_APP_API_URL: http://backend:5000

networks:
  registration_network:
    driver: bridge
```

### Problems Faced and Solutions

#### Problem 1: Container Exits Immediately After Running

**Symptom:** `docker-compose ps` shows containers in "Exited" state

**Root Causes:**
- Missing environment variables (MYSQL credentials)
- Application failed to start due to missing dependencies
- Port already in use

**Solutions Implemented:**
1. Created `.env` file with proper MySQL credentials
2. Added health checks in docker-compose.yml to detect failures
3. View container logs to identify the actual error:
   ```bash
   docker-compose logs backend
   ```
4. For port conflicts, stop existing containers:
   ```bash
   docker-compose down
   docker container prune
   ```

#### Problem 2: MySQL Credentials Not Working

**Symptom:** Backend container exits with error: `pymysql.err.OperationalError`

**Root Causes:**
- Hardcoded password in `app.py` with special characters not matching `.env`
- Missing environment variable configuration
- Password not properly escaped in connection string

**Solutions Implemented:**
1. Updated `backend/app.py` to read credentials from environment variables:
   ```python
   connection = pymysql.connect(
       host=os.getenv('MYSQL_HOST', 'localhost'),
       user=os.getenv('MYSQL_USER', 'root'),
       password=os.getenv('MYSQL_PASSWORD', 'Karuna%40%40123'),
       database=os.getenv('MYSQL_DB', 'registration_db'),
       port=int(os.getenv('MYSQL_PORT', 3306))
   )
   ```
2. Created `.env.example` with sensible defaults and documented format
3. Updated docker-compose.yml to pass environment variables to both services
4. Added startup logging to display configuration (masked passwords)

#### Problem 3: Frontend Cannot Connect to Backend

**Symptom:** Network requests fail with CORS or connection errors

**Root Causes:**
- Incorrect API URL in frontend (localhost instead of service name)
- Services not on same Docker network
- Backend not responding

**Solutions Implemented:**
1. Updated docker-compose.yml to use internal Docker DNS:
   ```yaml
   environment:
     REACT_APP_API_URL: http://backend:5000
   ```
2. Created shared network `registration_network` for service communication
3. Added `depends_on` clause to ensure backend starts before frontend
4. Added health checks to verify backend readiness

#### Problem 4: Dependencies Missing During Build

**Symptom:** `pip install` fails with: `error: gcc: command not found`

**Root Causes:**
- Build tools not installed in Python base image
- MySQL client libraries missing before pip install

**Solutions Implemented:**
1. Added system dependencies before `pip install`:
   ```dockerfile
   RUN apt-get update && apt-get install -y \
       default-libmysqlclient-dev \
       pkg-config \
       build-essential \
       gcc \
       g++ \
   ```
2. Cleaned up apt cache to reduce image size:
   ```dockerfile
   && rm -rf /var/lib/apt/lists/*
   ```
3. Used `--no-cache-dir` with pip to minimize image size

#### Problem 5: Persistent Data Loss

**Symptom:** Data disappears after container restart

**Causes:**
- Database stored in container's writable layer (ephemeral)

**Solutions Implemented:**
1. Added named volumes in docker-compose.yml
2. Database data persists across container lifecycle
3. Use `docker-compose down -v` only when intentionally clearing data

### Troubleshooting Checklist

```bash
# Check if all containers are running
docker-compose ps

# View detailed logs
docker-compose logs -f

# Rebuild images (clears cache)
docker-compose build --no-cache

# Reset everything and start fresh
docker-compose down -v
docker-compose up -d

# Test backend connectivity
curl http://localhost:5000/

# Test frontend in browser
http://localhost:3000

# Check network connectivity between services
docker-compose exec frontend curl http://backend:5000/
```

## �🚀 Getting Started

### Prerequisites

- **Node.js** (v14.0.0 or higher)
- **npm** (v6.0.0 or higher)
- **Python** (v3.8 or higher)
- **MySQL** (v5.7 or higher)

---

## 🐳 Quick Setup with Docker (Recommended)

### Prerequisites for Docker
- **Docker** (v20.0.0 or higher)
- **Docker Compose** (v1.29.0 or higher)

### Step 1: Clone/Download the project
```bash
cd /path/to/ecs-task
```

### Step 2: Create environment file
```bash
cp .env.example .env
```

Edit `.env` file with your desired MySQL credentials:
```env
MYSQL_HOST=mysql
MYSQL_USER=registration_user
MYSQL_PASSWORD=user_password
MYSQL_ROOT_PASSWORD=root_password
MYSQL_DB=registration_db
MYSQL_PORT=3306
FLASK_ENV=development
FLASK_DEBUG=False
REACT_APP_API_URL=http://localhost:5000
```

### Step 3: Start all services with Docker Compose
```bash
docker-compose up -d
```

This command will:
- Build and start the **MySQL database** container
- Build and start the **Flask backend** container
- Build and start the **React frontend** container
- Set up networking between containers

### Step 4: Access the application
- **Frontend:** Open http://localhost:3000 in your browser
- **Backend API:** http://localhost:5000
- **MySQL:** localhost:3306

### Useful Docker Commands
```bash
# View running containers
docker-compose ps

# View logs
docker-compose logs -f

# View specific service logs
docker-compose logs -f backend
docker-compose logs -f frontend
docker-compose logs -f mysql

# Stop all services
docker-compose stop

# Start services after stopping
docker-compose start

# Rebuild containers (if code changed)
docker-compose up -d --build

# Remove all containers and volumes
docker-compose down -v

# Access backend container shell
docker exec -it registration_backend bash

# Access frontend container shell
docker exec -it registration_frontend sh

# Access MySQL container
docker exec -it registration_mysql mysql -u root -p
```

### Sample Data
When using Docker Compose, the database is automatically initialized with the `database.sql` file. You get an admin user:
```
Email: admin@example.com
Password: admin123
```

---

## 📦 Traditional Setup (Without Docker)

### 1️⃣ Database Setup

#### Step 1: Connect to MySQL

```bash
mysql -u root -p
```

#### Step 2: Create Database and Table

```bash
source backend/database.sql
```

Or manually run the SQL commands:

```sql
CREATE DATABASE IF NOT EXISTS registration_db;
USE registration_db;

CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    phone VARCHAR(20) NOT NULL,
    password VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_email (email),
    INDEX idx_created_at (created_at)
);
```

### 2️⃣ Backend Setup

#### Step 1: Navigate to backend directory

```bash
cd backend
```

#### Step 2: Create and configure .env file

```bash
cp .env.example .env
```

Edit `.env` file with your MySQL credentials:

```env
MYSQL_HOST=localhost
MYSQL_USER=root
MYSQL_PASSWORD=your_password_here
MYSQL_DB=registration_db
MYSQL_PORT=3306
FLASK_ENV=development
FLASK_DEBUG=True
```

#### Step 3: Install dependencies

```bash
pip install -r requirements.txt
```

**Note:** If you encounter issues installing MySQLdb, try:

```bash
# For Ubuntu/Debian
sudo apt-get install python3-dev default-libmysqlclient-dev
pip install mysqlclient

# For macOS
brew install mysql
pip install mysqlclient

# Or use PyMySQL as alternative
pip install PyMySQL
```

#### Step 4: Run the backend server

```bash
python app.py
```

The backend server will run on `http://localhost:5000`

### 3️⃣ Frontend Setup

#### Step 1: Navigate to frontend directory

```bash
cd frontend
```

#### Step 2: Create and configure .env file

```bash
cp .env.example .env
```

Edit `.env` file (if needed):

```env
REACT_APP_API_URL=http://localhost:5000
REACT_APP_API_TIMEOUT=10000
```

#### Step 3: Install dependencies

```bash
npm install
```

#### Step 4: Run the frontend development server

```bash
npm start
```

The frontend will open automatically at `http://localhost:3000`

## 📡 API Endpoints

### Register User
- **Endpoint:** `POST /api/register`
- **Content-Type:** `application/json`
- **Request Body:**
```json
{
  "first_name": "John",
  "last_name": "Doe",
  "email": "john@example.com",
  "phone": "1234567890",
  "password": "password123"
}
```

- **Response (Success):**
```json
{
  "message": "Registration successful!",
  "data": {
    "first_name": "John",
    "last_name": "Doe",
    "email": "john@example.com"
  }
}
```

- **Status Code:** `201 Created`

### Get All Users
- **Endpoint:** `GET /api/users`
- **Response:**
```json
{
  "message": "Users retrieved successfully",
  "data": [
    {
      "id": 1,
      "first_name": "John",
      "last_name": "Doe",
      "email": "john@example.com",
      "phone": "1234567890",
      "created_at": "2024-01-15 10:30:00"
    }
  ],
  "count": 1
}
```

- **Status Code:** `200 OK`

### Get Single User
- **Endpoint:** `GET /api/users/<user_id>`
- **Response:**
```json
{
  "message": "User retrieved successfully",
  "data": {
    "id": 1,
    "first_name": "John",
    "last_name": "Doe",
    "email": "john@example.com",
    "phone": "1234567890",
    "created_at": "2024-01-15 10:30:00"
  }
}
```

- **Status Code:** `200 OK`

## 🗄️ MySQL Database Details

### Database: `registration_db`

### Table: `users`

| Column | Type | Constraint | Description |
|--------|------|-----------|-------------|
| id | INT | PRIMARY KEY, AUTO_INCREMENT | Unique user identifier |
| first_name | VARCHAR(100) | NOT NULL | User's first name |
| last_name | VARCHAR(100) | NOT NULL | User's last name |
| email | VARCHAR(255) | NOT NULL, UNIQUE | User's email address |
| phone | VARCHAR(20) | NOT NULL | User's phone number |
| password | VARCHAR(255) | NOT NULL | Hashed/plain password |
| created_at | TIMESTAMP | DEFAULT CURRENT_TIMESTAMP | Record creation timestamp |
| updated_at | TIMESTAMP | ON UPDATE CURRENT_TIMESTAMP | Last update timestamp |

### Indexes
- `idx_email` on email column
- `idx_created_at` on created_at column

## 🔧 Configuration Files

### Backend .env
```env
MYSQL_HOST=localhost          # MySQL server host
MYSQL_USER=root               # MySQL username
MYSQL_PASSWORD=your_pswd      # MySQL password
MYSQL_DB=registration_db      # Database name
MYSQL_PORT=3306               # MySQL port
FLASK_ENV=development         # Flask environment
FLASK_DEBUG=True              # Enable debug mode
```

### Frontend .env
```env
REACT_APP_API_URL=http://localhost:5000  # Backend API URL
REACT_APP_API_TIMEOUT=10000              # API timeout in ms
```

## 🔒 Security Notes

- ⚠️ **Password Handling:** Currently, passwords are stored in plain text in the database. For production, implement proper password hashing using `bcrypt` or `argon2`.
- ⚠️ **CORS:** Currently allowing all origins. Restrict to specific domains in production.
- ⚠️ **Environment Variables:** Never commit `.env` files with sensitive data. Use `.env.example` as a template.
- ⚠️ **Input Validation:** Implement more robust server-side validation and sanitization.
- ⚠️ **HTTPS:** Use HTTPS in production environments.

## 📦 Dependencies

### Frontend
- react@^18.2.0
- react-dom@^18.2.0
- axios@^1.4.0
- react-scripts@5.0.1

### Backend
- Flask==2.3.2
- flask-cors==4.0.0
- flask-mysqldb==1.0.1
- python-dotenv==1.0.0
- MySQLdb==1.2.5

## 📋 Sample Test Users

After running the database setup, you can use this admin user for testing:

```
Email: admin@example.com
Password: admin123
```

## 🐛 Troubleshooting

### Backend Issues

**MySQLdb installation fails:**
```bash
# Install with pip
pip install --upgrade setuptools wheel
pip install mysqlclient

# Or use PyMySQL instead
pip install PyMySQL
```

**Cannot connect to MySQL:**
- Check if MySQL service is running
- Verify MySQL credentials in `.env`
- Ensure database/port is correct

**CORS errors:**
- Ensure frontend is accessing the correct backend URL
- Check if Flask-CORS is installed

### Frontend Issues

**Port 3000 already in use:**
```bash
# Use different port
PORT=3001 npm start
```

**API calls failing:**
- Check if backend server is running on port 5000
- Verify API URL in `.env` file
- Check browser console for error messages

## 🚀 Production Deployment

### Backend (Flask)
- Use Gunicorn/uWSGI as application server
- Deploy on Heroku, AWS EC2, or similar
- Use environment variables for sensitive data
- Implement proper logging and monitoring

### Frontend (React)
- Run `npm run build` to create optimized production build
- Deploy on Netlify, Vercel, or AWS S3 + CloudFront
- Configure environment variables for production API URL

### Database
- Use managed MySQL service (AWS RDS, Google Cloud SQL, etc.)
- Enable SSL for database connections
- Set up regular backups
- Use strong passwords

## 📝 License

MIT License - feel free to use this project

## 👨‍💻 Contributing

Feel free to fork, modify, and contribute improvements!

---

**Happy Coding!** 🎉

For more information or issues, please open a GitHub issue.
