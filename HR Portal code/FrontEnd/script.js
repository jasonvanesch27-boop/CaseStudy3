async function loadEmployees() {
    const response = await fetch("/api/employees");

    if (!response.ok) {
        throw new Error("Failed to load employees");
    }

    const employees = await response.json();

    // Update dashboard statistics
    document.getElementById("total-employees").textContent =
        employees.length;

    document.getElementById("active-employees").textContent =
        employees.filter(employee => employee.status === "active").length;

    document.getElementById("pending-employees").textContent =
        employees.filter(employee => employee.status === "pending").length;

    document.getElementById("inactive-employees").textContent =
        employees.filter(employee => employee.status === "inactive").length;

    // Update employee table
    const table = document.getElementById("employee-table");
    table.innerHTML = "";

    employees.forEach(employee => {
        const row = table.insertRow();

        row.insertCell().textContent = employee.id;
        row.insertCell().textContent = employee.name;
        row.insertCell().textContent = employee.email;
        row.insertCell().textContent = employee.department;
        row.insertCell().textContent = employee.role;
        row.insertCell().textContent = employee.status;
        row.insertCell().textContent = "-";
    });
}


// Hire a new employee
async function hireEmployee(event) {
    event.preventDefault();

    const employee = {
        name: document.getElementById("name").value,
        email: document.getElementById("email").value,
        department: document.getElementById("department").value,
        role: document.getElementById("role").value
    };

    const response = await fetch("/api/employees", {
        method: "POST",
        headers: {
            "Content-Type": "application/json"
        },
        body: JSON.stringify(employee)
    });

    if (!response.ok) {
        throw new Error("Failed to create employee");
    }

    alert("Employee created successfully");
    window.location.href = "admin.html";
}


// Run functions when the page is loaded
document.addEventListener("DOMContentLoaded", () => {
    if (document.getElementById("employee-table")) {
        loadEmployees().catch(error => {
            console.error(error);
            alert("Failed to load employees");
        });
    }

    const form = document.getElementById("hire-form");

    if (form) {
        form.addEventListener("submit", event => {
            hireEmployee(event).catch(error => {
                console.error(error);
                alert("Failed to create employee");
            });
        });
    }
});