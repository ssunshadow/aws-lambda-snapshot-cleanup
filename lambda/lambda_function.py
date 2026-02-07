"""
AWS Lambda function to automatically delete EC2 snapshots older than one year.
Here is flow 
- Connects to AWS EC2 service
- Retrieves all EC2 snapshots in the region
- Filters snapshots older than the configured age (default: 365 days)
- Deletes identified old snapshots
- Logs all actions and errors
"""

import boto3
import logging
import os
from datetime import datetime, timezone
from botocore.exceptions import ClientError

# Configure logging
logger = logging.getLogger()
logger.setLevel(logging.INFO)

# Initialize EC2 client
ec2_client = boto3.client('ec2')

# Get configuration from environment variables
SNAPSHOT_AGE_DAYS = int(os.environ.get('SNAPSHOT_AGE_DAYS', '365'))
AWS_REGION = os.environ.get('AWS_REGION', 'us-west-2')


def is_snapshot_old(snapshot_start_time):
    """
    Check if a snapshot is older than the configured age.
    
    Args:
        snapshot_start_time: datetime object representing when the snapshot was created
        
    Returns:
        bool: True if snapshot is older than SNAPSHOT_AGE_DAYS, False otherwise
    """
    if snapshot_start_time.tzinfo is None:
        # If timezone-naive, assume UTC
        snapshot_start_time = snapshot_start_time.replace(tzinfo=timezone.utc)
    
    current_time = datetime.now(timezone.utc)
    age_delta = current_time - snapshot_start_time
    age_days = age_delta.days
    
    return age_days >= SNAPSHOT_AGE_DAYS


def get_all_snapshots():
    """
    Retrieve all EC2 snapshots in the region.
    
    Returns:
        list: List of snapshot dictionaries
    """
    try:
        logger.info(f"Retrieving all snapshots in region: {AWS_REGION}")
        
        snapshots = []
        paginator = ec2_client.get_paginator('describe_snapshots')
        
        # Get all snapshots (including those owned by the account)
        page_iterator = paginator.paginate(OwnerIds=['self'])
        
        for page in page_iterator:
            snapshots.extend(page.get('Snapshots', []))
        
        logger.info(f"Found {len(snapshots)} total snapshots")
        return snapshots
        
    except ClientError as e:
        logger.error(f"Error retrieving snapshots: {str(e)}")
        raise


def delete_snapshot(snapshot_id):
    """
    Delete a specific snapshot.
    
    Args:
        snapshot_id: ID of the snapshot to delete
        
    Returns:
        bool: True if deletion was successful, False otherwise
    """
    try:
        logger.info(f"Deleting snapshot: {snapshot_id}")
        ec2_client.delete_snapshot(SnapshotId=snapshot_id)
        logger.info(f"Successfully deleted snapshot: {snapshot_id}")
        return True
        
    except ClientError as e:
        error_code = e.response.get('Error', {}).get('Code', '')
        error_message = e.response.get('Error', {}).get('Message', '')
        
        if error_code == 'InvalidSnapshot.InUse':
            logger.warning(f"Snapshot {snapshot_id} is in use and cannot be deleted: {error_message}")
        elif error_code == 'InvalidSnapshot.NotFound':
            logger.warning(f"Snapshot {snapshot_id} not found (may have been already deleted): {error_message}")
        else:
            logger.error(f"Error deleting snapshot {snapshot_id}: {error_code} - {error_message}")
        
        return False


def lambda_handler(event, context):
    """
    Main Lambda handler function.
    
    Args:
        event: Event data passed to the function
        context: Runtime information
        
    Returns:
        dict: Summary of the cleanup operation
    """
    logger.info("Starting snapshot cleanup process")
    logger.info(f"Configuration: SNAPSHOT_AGE_DAYS={SNAPSHOT_AGE_DAYS}, AWS_REGION={AWS_REGION}")
    
    try:
        # Get all snapshots
        all_snapshots = get_all_snapshots()
        
        # Filter old snapshots
        old_snapshots = []
        for snapshot in all_snapshots:
            snapshot_id = snapshot.get('SnapshotId')
            start_time = snapshot.get('StartTime')
            
            if start_time and is_snapshot_old(start_time):
                old_snapshots.append({
                    'SnapshotId': snapshot_id,
                    'StartTime': start_time.isoformat(),
                    'VolumeSize': snapshot.get('VolumeSize', 'N/A'),
                    'Description': snapshot.get('Description', 'N/A')
                })
        
        logger.info(f"Found {len(old_snapshots)} snapshots older than {SNAPSHOT_AGE_DAYS} days")
        
        # Delete old snapshots
        deleted_count = 0
        failed_count = 0
        
        for snapshot_info in old_snapshots:
            snapshot_id = snapshot_info['SnapshotId']
            if delete_snapshot(snapshot_id):
                deleted_count += 1
            else:
                failed_count += 1
        
        # Prepare summary
        summary = {
            'statusCode': 200,
            'total_snapshots': len(all_snapshots),
            'old_snapshots_found': len(old_snapshots),
            'deleted_count': deleted_count,
            'failed_count': failed_count,
            'snapshot_age_days': SNAPSHOT_AGE_DAYS,
            'region': AWS_REGION
        }
        
        logger.info(f"Cleanup completed. Summary: {summary}")
        
        return summary
        
    except Exception as e:
        logger.error(f"Unexpected error in lambda_handler: {str(e)}", exc_info=True)
        return {
            'statusCode': 500,
            'error': str(e),
            'message': 'Failed to complete snapshot cleanup'
        }
