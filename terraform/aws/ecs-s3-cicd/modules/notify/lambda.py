import json
import urllib3
import os
from datetime import datetime, timezone, timedelta

def format_slack_message(pipeline_name, state, description, formatted_time, color):
    """Format message for Slack webhook"""
    return {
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
                "footer": "AWS CodePipeline"
            }
        ]
    }

def format_google_chat_message(pipeline_name, state, description, formatted_time, color):
    """Format message for Google Chat webhook"""
    # Google Chat color mapping
    status_emoji = "✅" if state == "SUCCEEDED" else "❌" if state == "FAILED" else "⚠️"

    return {
        "cards": [
            {
                "header": {
                    "title": f"{status_emoji} CodePipeline: {state}",
                    "subtitle": "AWS CodePipeline Notification"
                },
                "sections": [
                    {
                        "widgets": [
                            {
                                "keyValue": {
                                    "topLabel": "Pipeline",
                                    "content": pipeline_name
                                }
                            },
                            {
                                "keyValue": {
                                    "topLabel": "State",
                                    "content": state
                                }
                            },
                            {
                                "keyValue": {
                                    "topLabel": "Description",
                                    "content": description
                                }
                            },
                            {
                                "keyValue": {
                                    "topLabel": "Time (Vietnam)",
                                    "content": formatted_time
                                }
                            }
                        ]
                    }
                ]
            }
        ]
    }

def format_generic_message(pipeline_name, state, description, formatted_time):
    """Format generic message for other platforms"""
    return {
        "text": f"🔔 **CodePipeline Notification**\n\n"
                f"**Pipeline:** {pipeline_name}\n"
                f"**State:** {state}\n"
                f"**Description:** {description}\n"
                f"**Time (Vietnam):** {formatted_time}"
    }

def lambda_handler(event, context):
    webhook_url = os.environ['WEBHOOK_URL']
    platform = os.environ.get('NOTIFICATION_PLATFORM', 'slack').lower()

    print(f"Platform: {platform}")
    print(f"Event: {event}")

    m = json.loads(event['Records'][0]['Sns']['Message'])

    pipeline_name = m['detail']['pipeline']
    state = m['detail']['state']
    state_change_time = m['time']
    description = m['detailType']

    # Convert UTC time to Vietnam time (UTC+7)
    try:
        utc_time = datetime.fromisoformat(state_change_time.replace('Z', '+00:00'))
        vietnam_offset = timedelta(hours=7)
        vietnam_time = utc_time.replace(tzinfo=timezone.utc) + vietnam_offset
        formatted_time = vietnam_time.strftime('%Y-%m-%d %H:%M:%S') + ' (+07)'
    except Exception as e:
        print(f"Time conversion error: {e}")
        formatted_time = state_change_time

    # Color coding
    color = "#36a64f" if state == "SUCCEEDED" else "#ff0000" if state == "FAILED" else "#ffaa00"

    # Format message based on platform
    if platform == "slack":
        message = format_slack_message(pipeline_name, state, description, formatted_time, color)
    elif platform == "google_chat":
        message = format_google_chat_message(pipeline_name, state, description, formatted_time, color)
    else:  # generic
        message = format_generic_message(pipeline_name, state, description, formatted_time)

    # Send to webhook
    http = urllib3.PoolManager()
    response = http.request(
        'POST',
        webhook_url,
        body=json.dumps(message),
        headers={'Content-Type': 'application/json'}
    )

    print(f"Response status: {response.status}")

    return {
        'statusCode': response.status,
        'body': response.data.decode('utf-8')
    }