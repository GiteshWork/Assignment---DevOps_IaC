# DevOps / IaC Assignment: Small Production Demo

This repository contains the Infrastructure as Code (IaC) for a small, production-ready AWS infrastructure built with Terraform. The project demonstrates best practices for networking, container orchestration with ECS, and serverless APIs with API Gateway and Lambda.

---

## Architecture Diagram

The infrastructure consists of a three-tier VPC, an ECS cluster for container hosting, and a serverless API for file uploads.

```
+---------------------------------------------------------------------------------+
| AWS Cloud                                                                       |
|                                                                                 |
|  +---------------------------------------------------------------------------+  |
|  | VPC (10.0.0.0/16)                                                         |  |
|  |                                                                           |  |
|  |   +--------------------------+     +------------------------------------+   |  |
|  |   | Public Subnet (10.0.1.0/24)|     | API Gateway (HTTP API)             |   |  |
|  |   |                          |     |                                    |   |  |
|  |   |  +-------------------+   |     |   POST /upload                     |   |  |
|  |   |  |      ALB        +<-----(INTERNET)---->+          |                      |   |  |
|  |   |  +-------------------+   |     |          |                      |   |  |
|  |   |           |            |     |          v                      |   |  |
|  |   |  +-------------------+   |     |  +-------------------+        |   |  |
|  |   |  |   NAT Gateway   |   |     |  | Lambda Function   |        |   |  |
|  |   |  +-------------------+   |     |  +-------------------+        |   |  |
|  |   +--------------------------+     |          |                      |   |  |
|  |                                    |          v                      |   |  |
|  |   +--------------------------+     |  +-------------------+        |   |  |
|  |   | Private App Subnet (10.0.2.0/24)|   |  | S3 Bucket         |        |   |  |
|  |   |                          |     |  +-------------------+        |   |  |
|  |   |   +------------------+   |     +------------------------------------+   |  |
|  |   |   | ECS EC2 Cluster  |   |                                            |  |
|  |   |   |------------------|   |     +------------------------------------+   |  |
|  |   |   | nginx-a service  |   |     | CloudWatch Logs                    |   |  |
|  |   |   | nginx-b service  |   |     +------------------------------------+   |  |
|  |   |   +------------------+   |                                            |  |
|  |   +--------------------------+                                            |  |
|  |                                                                           |  |
|  +---------------------------------------------------------------------------+  |
|                                                                                 |
+---------------------------------------------------------------------------------+
```

---

## Core Features

* [cite_start]**Modular Terraform:** Code is structured into reusable modules (`vpc`, `iam`, `ecs`, `alb`, `lambda_s3_api`). [cite: 52]
* [cite_start]**Secure Networking:** A VPC with public and private subnets across 3 tiers (public, app, data) to ensure network isolation. [cite: 7, 8]
* [cite_start]**Container Orchestration:** An ECS cluster on EC2 instances managed by an Auto Scaling Group for resilience. [cite: 9, 10, 11]
* [cite_start]**Load Balancing:** An Application Load Balancer distributes traffic in a round-robin fashion across two distinct Nginx services (`nginx-a` and `nginx-b`). [cite: 15, 17, 21]
* [cite_start]**Serverless API:** A file upload API built with API Gateway and a Python Lambda function, storing files securely in a private S3 bucket. [cite: 23, 24, 25]
* [cite_start]**Security:** Least-privilege IAM roles and policies for all services to ensure they only have the permissions they require. [cite: 28, 30]
* [cite_start]**CI/CD:** A GitHub Actions workflow that automatically validates the Terraform code on every push and pull request. [cite: 50, 81]

---

## Tech Stack

* **IaC:** Terraform
* **Cloud:** AWS
* [cite_start]**Containers:** Docker, Amazon ECS (EC2 launch type) [cite: 46]
* [cite_start]**Serverless:** AWS Lambda (Python), API Gateway [cite: 47, 48]
* [cite_start]**Storage:** Amazon S3 [cite: 49]
* [cite_start]**CI/CD:** GitHub Actions [cite: 50]

---

## Prerequisites

* An AWS Account
* Terraform CLI installed
* AWS CLI installed and configured with credentials

---

## Deployment

1.  **Clone the repository:**
    ```sh
    git clone <your-repo-url>
    cd <repo-name>
    ```

2.  **Navigate to the demo environment:**
    ```sh
    cd environments/demo
    ```

3.  **Initialize Terraform:**
    ```sh
    terraform init
    ```

4.  **Plan the deployment:**
    ```sh
    terraform plan
    ```

5.  **Apply the configuration:**
    ```sh
    terraform apply
    ```

---

## How to Test

### Testing the Nginx Load Balancer

1.  **Get the ALB DNS name:**
    ```sh
    terraform output alb_dns_name
    ```

2.  **Use a loop to see the round-robin load balancing in action:**
    ```sh
    # Replace ALB_DNS_NAME with the output from the previous command
    while true; do curl http://ALB_DNS_NAME; sleep 1; done
    ```
    **Expected Output:** The HTML content will alternate between the "Service A" and "Service B" pages.

### Testing the File Upload API

1.  **Get the API endpoint URL:**
    ```sh
    terraform output api_endpoint
    ```

2.  **Create a sample file:**
    ```sh
    echo "This is a test file." > my-test-file.txt
    ```

3.  **Upload the file using `curl`:**
    ```sh
    # Replace API_ENDPOINT with the output from step 1
    curl -X POST \
      --data-binary "@my-test-file.txt" \
      -H "Content-Type: application/octet-stream" \
      -H "x-file-name: my-upload.txt" \
      API_ENDPOINT/upload
    ```
    **Expected Output:** A JSON response confirming success.
    ```json
    {"message": "File uploaded successfully!", "bucket": "devops-demo-uploads-...", "fileName": "my-upload.txt"}
    ```
    **Verification:** The file `my-upload.txt` will appear in the S3 bucket, and logs will be visible in the Lambda function's CloudWatch log group.

---

## Cleanup

To destroy all the infrastructure and avoid incurring costs, run the following command from the `environments/demo` directory:

```sh
terraform destroy
```