3 Tier Application V1 Write up

-------------------------------------------------------------------------------------------------------------------------------------------------------------------

**Project Objectives**

Create a three tier application to act as a visitor ledger to accurately track how many visits have been made to the web tier EC2 instances. The architecture will be comprised of the aforementioned web tier of EC2 instances, compute layer EC2 instances and finally a database tier of RDS instances. Security will be a priority with Security Group rules keeping unnecessary ports and protocols out of operation to reduce attack surface. This entire project will be created in Terraform IaC and architecture diagrams will be provided.

-------------------------------------------------------------------------------------------------------------------------------------------------------------------

**Infrastructure Design Overview**

This 3-tier architecture is deployed across two Availability Zones (us-east-1a and 1b) to ensure high availability, with infrastructure managed via Terraform and state persisted in an S3 backend. Both the web and application tiers utilize Auto Scaling Groups and Launch Templates for elasticity, currently serving static status messages through bootstrap scripts. While the compute layers are redundant, the RDS MySQL database is provisioned in a single Availability Zone to optimize for Free Tier costs, though the underlying networking is structurally prepared for a Multi-AZ production transition.

Inbound traffic is managed by an internet-facing Application Load Balancer in the web tier, which currently handles insecure HTTP requests on port 80 due to the absence of a Route 53 registered domain. Traffic is then passed to an internal ALB that connects the web and application layers. This application tier is designed to act as a logic bridge, translating incoming HTTP requests into SQL queries to communicate with the RDS instance on port 3306. This ensures that the database remains isolated, only receiving translated data requests rather than direct user traffic.

To maintain security while allowing for system updates, the application and database tiers are isolated in private subnets. Outbound connectivity is facilitated by a NAT Gateway with a static Elastic IP located in the public subnet, which masks the private IP addresses of internal instances and ensures they remain unreachable from the public internet. While current configurations utilize hardcoded availability zones, future iterations will implement dynamic data blocks for better regional portability and more restrictive egress rules to further harden the environment's security posture.

-------------------------------------------------------------------------------------------------------------------------------------------------------------------

Design Tradeoffs
See V2

-------------------------------------------------------------------------------------------------------------------------------------------------------------------

Cost Analysis
See V2

-------------------------------------------------------------------------------------------------------------------------------------------------------------------

**Services Used**

* IaC: Terraform
* Compute: EC2, Auto Scaling Groups, Launch Templates
* Networking: VPC, Subnets, Internet Gateway, NAT Gateway, Application Load Balancers (ALB), Route Tables
* Database: RDS (MySQL)
* Security & Storage: Security Groups, IAM, S3 (Remote State)

-------------------------------------------------------------------------------------------------------------------------------------------------------------------
**Improvements to be made**
* Add a Route 53 certificate and allow the web tier ALB and EC2 instances to accept and utilise HTTPS traffic
* Have the Web tier EC2 instances do more than just display a static message
* Make the app tier EC2 instances function beyond a static message by adding logic to be able to write MySQL queries to the database and be able to retrieve them.
* On the ALBs, change the egress rule to only allow specific traffic to leave the VPC. Only port 80 HTTP will be needed with the exception of the database Security Group which needs pot 3306
* RDS database can be made to run in multi AZ mode
* Change the hardcoded regions of the subnets from us-east-1a and b to change to the a and b availability zones of the specified region automatically with a data block in the networking.tf file
* Define the IAM roles in their own file or use another devops tool to manage these
