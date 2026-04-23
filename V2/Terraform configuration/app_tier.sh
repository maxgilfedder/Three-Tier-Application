#!/bin/bash

# 1. Update system and install dependencies
sudo yum update -y
sudo yum install -y python3-pip mariadb-devel gcc

# 2. Create the app directory and set permissions
sudo mkdir -p /app
sudo chown ec2-user:ec2-user /app
cd /app

# 3. Install Python packages
pip3 install flask mysql-connector-python

# 4. Write the Python API script
# IMPORTANT: Ensure 'EOF' below is flush left with no spaces before it
cat <<EOF > app.py
from flask import Flask, jsonify
import mysql.connector
import time
import sys

app = Flask(__name__)

db_config = {
    'host': '${db_endpoint}',
    'user': '${db_user}',
    'password': '${db_pass}',
    'database': '${db_name}'
}

def init_db():
    conn = mysql.connector.connect(**db_config)
    cursor = conn.cursor()
    cursor.execute('''
        CREATE TABLE IF NOT EXISTS visitors (
            id INT AUTO_INCREMENT PRIMARY KEY,
            visit_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    ''')
    conn.commit()
    cursor.close()
    conn.close()

@app.route('/')
@app.route('/api/visitors', methods=['GET'])
def get_visitors():
    try:
        conn = mysql.connector.connect(**db_config)
        cursor = conn.cursor()
        cursor.execute("INSERT INTO visitors () VALUES ()")
        conn.commit()
        cursor.execute("SELECT COUNT(*) FROM visitors")
        count = cursor.fetchone()[0]
        cursor.close()
        conn.close()
        return jsonify({"count": count, "message": "Success from App Tier"})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

if __name__ == '__main__':
    # Try to initialize the database every time the app starts
    for i in range(10): # Increased to 10 tries for extra safety
        try:
            init_db()
            print("Database initialized")
            break
        except Exception as e:
            print(f"Waiting for DB... Attempt {i+1}. Error: {e}")
            time.sleep(10)
    
    # Start the Flask app on port 80
    app.run(host='0.0.0.0', port=80)
EOF

# 5. Start the application using sudo (to allow Port 80)
# Use 'nohup' so the process survives the shell closing
sudo nohup python3 app.py > /app/app.log 2>&1 &
