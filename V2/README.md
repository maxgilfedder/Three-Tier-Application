3 Tier Application v2 


**Objective**

Evolve the three tier architecture from version 1 and implement changes to produce a functional and dynamic ledger rather than just the static images as seen previously. This ledger will enforce end to end HTTPS encryption with SSL termination rather than accepting insecure HTTP for public traffic. Secure identity based remote management will be implemented for debugging purposes on the EC2 instances in both app and web tiers.

-------------------------------------------------------------------------------------------------------------------------------------------------------------------

**Key Changes and fixes**

HTTPS protocol Integration
* Registered resta.uk in Route 53
* Implemented Amazon certificate manager with DNS validation 
* Updated Internet Facing LAB to accept HTTPS traffic on port 443 along with relevant Security Groups

Traffic Redirect Enforcement for port 80
* Removed Target Group ARNs from ALBs on port 80
* Implemented 301 Redirect to port 443

Architecturally decoupled HTTP listener 
* Disconnected HTTP listener from web tier
* Replace default action on HTTP listener from ‘Forward’ , to ‘Redirect’

Automated Service Discovery
* Utilised ’templatefile’ to inject database endpoints and app tier DNS in ec2 instance startup scripts
* Replace any hardcoded IP addresses in application

Idempotent Provisioning
* Added IF NOT EXIST logic to web_tier.sh and app_tier.sh files

Identity Based Remote Management 
* Created iam.tf with ‘aws_iam_role’ , ‘aws_iam_role_policy_attachment’ , ‘aws_iam_instance_profile’
* Attached IAM instance profile to Auto Scaling Group Launch template
* Removed Port 22 access completely for SSH

Full application health monitoring 
* Updated target group health checks from / to /api/visitors 

RDS Changed to run in Multi AZ mode
* multi_az option in database instance has been change to true

Removed 0.0.0.0/0 egress rules where possible
* Changed egret rules to appropriate subnet and ports across load balancers, security groups and databases

Removed Hardcoded Availability Zones
* Added aws_availability_zones data block
* Changed availability_zone in subnets for data.aws_availability_zones.available.names[0] , [1]

Removed inline Security Group Policies
* Created aws_security_group_rule resources
-------------------------------------------------------------------------------------------------------------------------------------------------------------------


**Result of changes**

Verified End to End Security via SSL Termination on the Internet Facing Load Balancer
* Allows for the users browser to mark resta.uk as safe and secure with the padlock on the search bar. Without this, the application is not usable by the public.
* Users can now search the resta.uk Alias Record and reach the application rather than having to copy and paste the DNS name of the ALB through DNS abstraction.

Internet Facing Load Balancer now only accepts HTTPS Traffic
* Any HTTP traffic receives the 301 redirect instead of being able to proceed I not the application as in Version 1.
* All traffic that is able to reach inside the application has arrived as encrypted HTTPS and decrypted by the ALB and passed inwards.

Increase Architecture Portability 
* ‘${db_endpoint}’ and '${db_user}' are defined in the launch templates in compute.tf rather than in the app_tier.sh file itself, removing any hardcoded DNS names that would break the application upon recreation
* Application is now region and account agnostic
* Decoupled terraform files from scripts as terraform acts as the source 
* Can now be deployed in any AWS region after availability zones replaced with data block, I stead of changing region and receiving ‘Invalid Parameter’ error.

Self Healing and Horizontal Scalability
* /api/visitors means that the health checks are being asked all the way through the application from the web tier to the app tier and then to the database rather than / which just pings the web tier.
* Autoscaling groups can now recreate unhealthy instances in both app and web tiers if they do not receive a 200 healthy response 
* IF NOT EXIST logic on .sh files means these new nodes seamlessly integrate into the RDS source of truth if they detect the schema instead of crashing or attempting to duplicate tables.

Reduced Attack Surface
* Port 22 is now completely closed off, reducing attack surface 
* Admin access is managed by IAM identity centre, rather than both less secure and more complex SSH keys.
* Application tiers can now only egress necessary ports and subnets rather than needlessly open end ports for the principle of least privilege 

RDS Highly Available
* RDS is now resilient to a single availability zone failure as there is now a synchronous replica in another A
* This takes RDS out of the free tier but makes the application more resilient to failure 

Fixed Circular dependency errors
* Prevent graph cycles during terraform provisioning with standalone security group rules

-------------------------------------------------------------------------------------------------------------------------------------------------------------------

**Trade Offs and Considerations**

Multi AZ RDS Deployment- RDS running in a single AZ is free tier eligible, but this represent a single point of failure fro the datable tier. Multi AZ mode is not free but allows for the database to be highly available across a region via a synchronous standby replica instance.

SSL Termination on InternetFacing ALB- SSL termination takes place on the InternetFacing ALB rather than on any of the EC2 instances in the applicationCertificate management is also centralised in Amazon Certificate Manager. This reduces the CPU load on these instances but does mean that traffic being passed back from the ALB and back towards it in the application is unencrypted HTTP traffic. In an enterprise environment, end to end encryption would be necessary to achieve ‘Zero Trust’ even from tier to tier communication such as the web tier tot the compute tier. This would require SSL certifications on each EC2 instance.

Static Variables Injection with Terraform- Database endpoints and environment variables in the user data are injected into the instances when they are created with terraform apply with the ‘templatefile’ function which is simple and efficient, but completely immutable. However, to receive any new variables, the instances would need a complete restart and do not have the capacity to change variables in a single lifetime. Using a tool such as AWS AppConfig would allow for configuration changes to variables within a single lifetime, reaching downtime significantly, but unnecessary for this application.

SSM over port 22 SSH- Systems Manager is the only way for me to access the EC2 instances in this application meaning I have a hard dependency on the SSM agent and AWS API. In the event of a failure with these services, I do not have another method for access. With this considered, it is still worth accessing the instances this way over the alternative of opening port 22 and opening a vulnerability for threats such as brute force attacks or port scanning by accessing the instances with SSH client and a .pem key pair. The reduced attack surface of SSM access means no need to rotate or manage .pem files or manage further security considerations for an open port 22, instead IAM is used for authentication.

Idempotence via Bash Script- Idempotence is achieved with ‘IF NOT EXIST’ logic in the .sh scripts in this application for simplicity and speed. However, this solution may not scale up to enterprise level and would instead require a dedicated tool such as Ansible or Chef. This is because these tools have state management functionality for reading errors and offer significant more utility that just manually parsing through error messages which would be time consuming to audit.

NAT Gateway for Outbound Connectivity- Although the most expensive part of this project, the NAT Gateway allows the App tier and Database Tier to be in private subnets. This gateway abstracts these tiers from the public internet and is realistic for enterprise security standards. These subnets have one way connectivity for SSM communication for example but it is impossible for anything outside of the application to establish a connection

-------------------------------------------------------------------------------------------------------------------------------------------------------------------

**Services Used**

IaC
* Terraform

Compute

* Amazon EC2
* Amazon EC2 Auto Scaling Groups
* AWS Launch Templates

Networking

*  Amazon VPC
* Elastic Load Balancing
* Internal ALB
* Amazon Route 53
* NAT Gateway
* Internet Gateway
* Route Tables

Storage

* Amazon RDS
* Amazon EBS
* * S3 (Remote State)

Security
* AWS Certificate Manager
* AWS IAM
* VPC Security Groups
* Amazon System Manager
* S3 (Remote State)

-------------------------------------------------------------------------------------------------------------------------------------------------------------------


**📊 Infrastructure Cost Summary**
Total Monthly Spend: ≈$148.96

🗄️ Database Layer
RDS MySQL Instance — ≈$24.82

Config: db.t3.micro | Multi-AZ: True

⚡ Compute
EC2 Instances — ≈$33.87

Config: 4x t2.micro (2 Web, 2 App)

🌐 Networking & Traffic
Managed NAT Gateway — ≈$32.85

Detail: 1 Managed Gateway (Hourly Base)

Application Load Balancers — ≈$32.85

Detail: 2x ALB (Base)

Public IPv4 Addresses — ≈$18.25

Detail: ≈5 IPs (NAT EIP, 2 Web Nodes, ALB)

💾 Storage & DNS
Storage (EBS & RDS) — ≈$5.82

Detail: 32GB EBS (4x8) + 20GB RDS

Route 53 — $0.50

Detail: 1 Hosted Zone (resta.uk)

Remove web tier public IPs- Web tier EC2 instances are assigned public IPs, but they are not necessary because they are sat behind the Internet facing ALB. Change map_public_ip_on_launch to false instead. Could save $7.50 a month

Single RDS deployment- As this is just for testing, there is no real need for multi az deployment of the RDS instance. Could save $12.41 a month

Total potential savings: $36.51
New Monthly Cost: $112.45

-------------------------------------------------------------------------------------------------------------------------------------------------------------------

**Outcome**

This iteration successfully evolved the application from a basic static three-tier deployment into a production-style, security-hardened and dynamically provisioned architecture. End-to-end HTTPS was implemented with enforced TLS termination at the ALB, ensuring all external traffic is encrypted and the application is safely accessible via a stable Route 53 domain. The system now supports identity-based management via AWS SSM, removing SSH exposure entirely and significantly reducing the attack surface. Infrastructure became fully portable and environment-agnostic through the removal of hardcoded values and improved Terraform-driven configuration injection, allowing repeatable deployments across regions and accounts. Health checks and auto scaling improvements introduced true self-healing behaviour across tiers, while database high availability and network segmentation improved resilience and fault tolerance. Cost analysis and trade-offs further demonstrated an understanding of real-world architectural constraints and optimisation decisions. Overall, the project now represents a secure, scalable, and maintainable cloud-native architecture with clear alignment to enterprise-grade design principles.

-------------------------------------------------------------------------------------------------------------------------------------------------------------------


### Meta Analysis

Version 2 of this project significantly improved my ability to communicate technical architecture in a clear, structured, and stakeholder-friendly format.

- **Structured Documentation:**  
  Evolved from an unstructured 2000-word draft into a concise, well-organised document with dedicated sections such as *Cost & Alternatives* and *Trade-offs & Considerations*. This mirrors how architecture decisions are presented in real-world environments.

- **Clarity Over Volume:**  
  Shifted from verbose explanations to focused, high-signal documentation. Detailed implementation logic is now captured directly within Terraform (`.tf`) files as inline comments, keeping architecture documentation concise and decision-focused.

- **Documentation as a Continuous Process:**  
  Adopted an iterative approach—writing documentation alongside development rather than retrospectively. This ensures accuracy, better decision tracking, and clearer reasoning.

- **Separation of Concerns:**  
  Established a clear boundary between:
  - **Architecture documentation** (design decisions, trade-offs, outcomes)  
  - **Implementation detail** (Terraform code and comments)

- **Efficiency Gains for Future Work:**  
  These improvements will significantly reduce delivery time for future projects while increasing the quality and professionalism of outputs.
-------------------------------------------------------------------------------------------------------------------------------------------------------------------

**Improvements to be made in V3** 
* Fix issue where ledger count rises unexpectedly 
* Implement observability with CloudWatch
* Implement Defence in depth with WAF
* Decouple in infrastructure from one another and instead implement an event driven architecture with SQS and Lambda
* Automate updating the Alias record with new InternetFacingLoadBalancer ALB each time the infrastructure is created rather than doing so manually
* Remove unnecessary NAT GW and update existing gateway to do the work of the internal and internet facing gateways
* Remove web tier public IPs

