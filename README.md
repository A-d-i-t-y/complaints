# Hostel Complaint Tracker

Real-world problem: hostel/college mein students complaints (water, wifi, electricity, cleaning, food) WhatsApp pe bhejte hain aur woh kho jaati hain. Yeh app complaints ko ek jagah track karta hai: submit -> open -> in progress -> resolved.

**Is project mein Docker / CI / cloud / kuch bhi DevOps ka setup NAHI hai. Woh sab tumhe khud karna hai.**

## Structure

```
hostel-complaints/
├── backend/            Node.js + Express REST API (port 5000)
│   ├── src/            app.js, server.js, store.js, validate.js
│   ├── test/           unit/integration tests (node --test)
│   ├── package.json
│   └── .env.example
└── frontend/           Plain HTML/CSS/JS (no build step)
    ├── index.html
    ├── app.js
    ├── config.js       <- API_URL yahan set hota hai
    └── style.css
```

## Local run (bina Docker ke)

Requirement: Node.js 18+

### 1. Backend
```
cd backend
npm install
copy .env.example .env      (Windows)   |   cp .env.example .env   (Linux/Mac)
npm start
```
API: http://localhost:5000/health

Default mein **in-memory storage** use hoti hai (restart pe data jata hai).
PostgreSQL ke saath chalane ke liye `.env` mein `DATABASE_URL` uncomment karo.

### 2. Frontend
Naye terminal mein:
```
cd frontend
npx serve -l 3000            (ya)   python -m http.server 3000
```
Browser: http://localhost:3000

### 3. Tests
```
cd backend
npm test
```

## API endpoints

| Method | Path                           | Description                |
|--------|--------------------------------|----------------------------|
| GET    | /health                        | Liveness check             |
| GET    | /ready                         | Readiness (DB check)       |
| GET    | /api/complaints?status=open    | List (optional filter)     |
| POST   | /api/complaints                | Create                     |
| PATCH  | /api/complaints/:id/status     | Update status              |
| DELETE | /api/complaints/:id            | Delete                     |

POST body:
```json
{ "title": "No water", "description": "Tap dry since morning", "category": "water", "roomNo": "B-204" }
```

## Env variables

| Var          | Default | Meaning                                          |
|--------------|---------|--------------------------------------------------|
| PORT         | 5000    | API port                                         |
| DATABASE_URL | (none)  | Postgres connection string; khali = in-memory    |

Frontend ka API URL `frontend/config.js` mein hai.

---

## DevOps practice ideas (tumhare karne ke liye)

**Level 1 - Containerization**
- [ ] backend ka Dockerfile (non-root user, .dockerignore, small image)
- [ ] frontend ka Dockerfile (nginx pe static serve)
- [ ] docker-compose.yml: frontend + backend + postgres, volume for DB, healthchecks, depends_on
- [ ] `.env` handling / secrets

**Level 2 - CI/CD**
- [ ] GitHub Actions: `npm test` on every push/PR
- [ ] Docker image build + push to Docker Hub / GHCR
- [ ] Auto-deploy to a VM / EC2 over SSH

**Level 3 - Infra & Cloud**
- [ ] nginx reverse proxy (`/` -> frontend, `/api` -> backend)
- [ ] AWS EC2 / RDS pe deploy, HTTPS with Let's Encrypt
- [ ] Terraform se infra banao
- [ ] Ansible se server configure karo

**Level 4 - Orchestration & Observability**
- [ ] Kubernetes manifests (Deployment, Service, ConfigMap, Secret, Ingress), liveness = /health, readiness = /ready
- [ ] Helm chart
- [ ] Prometheus + Grafana (backend mein `/metrics` khud add karo)
- [ ] Log aggregation, alerts

**Level 5 - Security**
- [ ] Trivy se image scan, `npm audit` in pipeline
- [ ] Secrets ko GitHub Secrets / AWS Secrets Manager mein rakho
