from fastapi import FastAPI
import mysql.connector
import os
from pydantic import BaseModel

app = FastAPI()

class Employee(BaseModel):
    name: str
    email: str
    department: str
    role: str


def get_db_connection():
    return mysql.connector.connect(
        host=os.environ["DB_HOST"],
        database=os.environ["DB_NAME"],
        user=os.environ["DB_USER"],
        password=os.environ["DB_PASSWORD"],
        ssl_ca="/app/global-bundle.pem",
        ssl_verify_cert=True,
        ssl_verify_identity=True
    )


@app.get("/api/health")
def health_check():
    return {"status": "online"}


@app.get("/api/employees")
def get_employees():
    connection = get_db_connection()
    cursor = connection.cursor(dictionary=True)

    try:
        cursor.execute("SELECT * FROM employees")
        employees = cursor.fetchall()
        return employees
    finally:
        cursor.close()
        connection.close()


@app.post("/api/employees", status_code=201)
def create_employee(employee: Employee):
    connection = get_db_connection()
    cursor = connection.cursor()

    try:
        cursor.execute(
            "INSERT INTO employees (name, email, department, role) VALUES (%s, %s, %s, %s)",
            (employee.name, employee.email, employee.department, employee.role)
        )
        connection.commit()

        return {
            "message": "Employee created",
            "id": cursor.lastrowid,
            "status": "pending"
        }
    finally:
        cursor.close()
        connection.close()
