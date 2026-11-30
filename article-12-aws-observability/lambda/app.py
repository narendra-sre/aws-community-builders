import json
import logging
import os
import time
import uuid

logger = logging.getLogger()
logger.setLevel(logging.INFO)

PROJECT_NAME = os.environ.get("PROJECT_NAME", "article-12-observability")


def response(status_code, body):
    return {
        "statusCode": status_code,
        "headers": {"content-type": "application/json"},
        "body": json.dumps(body),
    }


def handler(event, context):
    request_id = getattr(context, "aws_request_id", str(uuid.uuid4()))
    path = event.get("path", "/")
    method = event.get("httpMethod", "UNKNOWN")

    logger.info(json.dumps({
        "level": "INFO",
        "event": "request_received",
        "project": PROJECT_NAME,
        "request_id": request_id,
        "method": method,
        "path": path,
    }))

    if path.rstrip("/") == "/error":
        logger.error(json.dumps({
            "level": "ERROR",
            "event": "intentional_test_error",
            "project": PROJECT_NAME,
            "request_id": request_id,
            "message": "Intentional failure route used to validate error observability.",
        }))
        raise RuntimeError("Intentional test error for observability validation")

    # A small, bounded workload so the Duration metric is visible.
    time.sleep(0.15)

    payload = {
        "message": "AWS observability demo is healthy",
        "project": PROJECT_NAME,
        "request_id": request_id,
        "timestamp_epoch": int(time.time()),
        "observability": {
            "metrics": "Amazon CloudWatch",
            "logs": "Amazon CloudWatch Logs",
            "traces": "AWS X-Ray",
            "audit": "AWS CloudTrail",
        },
    }

    logger.info(json.dumps({
        "level": "INFO",
        "event": "request_completed",
        "project": PROJECT_NAME,
        "request_id": request_id,
        "status": "success",
    }))

    return response(200, payload)
