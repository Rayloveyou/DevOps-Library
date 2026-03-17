import json
import urllib3
import os
from datetime import datetime, timezone, timedelta

def lambda_handler(event, context):
    slack_webhook_url = os.environ['SLACK_WEBHOOK_URL']
    print(event)
    m = json.loads(event['Records'][0]['Sns']['Message'])

    pipeline_name = m['detail']['pipeline']
    state = m['detail']['state']
    state_change_time = m['time']
    description = m['detailType']
    
    # Convert UTC time to Vietnam time (UTC+7) using built-in datetime
    try:
        utc_time = datetime.fromisoformat(state_change_time.replace('Z', '+00:00'))
        vietnam_offset = timedelta(hours=7)
        vietnam_time = utc_time.replace(tzinfo=timezone.utc) + vietnam_offset
        formatted_time = vietnam_time.strftime('%Y-%m-%d %H:%M:%S') + ' (+07)'
    except Exception as e:
        print(f"Time conversion error: {e}")
        formatted_time = state_change_time  # Fallback to original time
    
    # Slack message format with color coding
    color = "#36a64f" if state == "SUCCEEDED" else "#ff0000" if state == "FAILED" else "#ffaa00"
    
    slack_message = {
        "attachments": [
            {
                "color": color,
                "fields": [
                    {
                        "title": "Pipeline",
                        "value": pipeline_name,
                        "short": True
                    },
                    {
                        "title": "State", 
                        "value": state,
                        "short": True
                    },
                    {
                        "title": "Description",
                        "value": description,
                        "short": False
                    },
                    {
                        "title": "Time (Vietnam)",
                        "value": formatted_time,
                        "short": False
                    }
                ],
                "footer": "AWS CodePipeline",
                "ts": int(event.get('timestamp', 0))
            }
        ]
    }
    
    http = urllib3.PoolManager()
    response = http.request(
        'POST',
        slack_webhook_url,
        body=json.dumps(slack_message),
        headers={'Content-Type': 'application/json'}
    )
    
    return {
        'statusCode': response.status,
        'body': response.data.decode('utf-8')
    }