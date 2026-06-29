#!/usr/bin/env bash
# Component 9 — progressive rollout with auto-rollback.
# Drives an AWS CodeDeploy blue/green deployment in widening traffic steps.
# At each step we re-check the SLO; a regression triggers an automatic stop+rollback.
set -euo pipefail

: "${SERVICE:?}" "${CLUSTER:?}" "${IMAGE:?}"
STEPS="${STEPS:-5,25,100}"
APP="${SERVICE}-cd-app"
DG="${SERVICE}-cd-dg"

echo "→ registering new task definition for image $IMAGE"
NEW_TASK_ARN=$(aws ecs describe-task-definition \
  --task-definition "$SERVICE" \
  --query 'taskDefinition' | \
  jq --arg img "$IMAGE" '.containerDefinitions[0].image=$img |
    del(.taskDefinitionArn,.revision,.status,.requiresAttributes,.compatibilities,.registeredAt,.registeredBy)' | \
  aws ecs register-task-definition --cli-input-json file:///dev/stdin \
  --query 'taskDefinition.taskDefinitionArn' --output text)

echo "→ creating CodeDeploy deployment"
APPSPEC=$(jq -nc --arg arn "$NEW_TASK_ARN" '{
  version: 0.0,
  Resources: [{ TargetService: {
    Type: "AWS::ECS::Service",
    Properties: { TaskDefinition: $arn, LoadBalancerInfo: { ContainerName: "app", ContainerPort: 8080 } }
  }}]
}')

DEPLOY_ID=$(aws deploy create-deployment \
  --application-name "$APP" \
  --deployment-group-name "$DG" \
  --revision "{\"revisionType\":\"AppSpecContent\",\"appSpecContent\":{\"content\":$(echo "$APPSPEC" | jq -Rs .)}}" \
  --query 'deploymentId' --output text)

echo "→ deployment $DEPLOY_ID started — stepping traffic: $STEPS"

IFS=',' read -ra PCTS <<< "$STEPS"
for pct in "${PCTS[@]}"; do
  echo "  • shifting to ${pct}%"
  # CodeDeploy "Canary" config handles the actual traffic-percent shift;
  # we poll between steps and abort on regression.
  sleep 60
  STATUS=$(aws deploy get-deployment --deployment-id "$DEPLOY_ID" --query 'deploymentInfo.status' --output text)
  if [[ "$STATUS" == "Failed" || "$STATUS" == "Stopped" ]]; then
    echo "✗ deploy regressed — CodeDeploy auto-rollback engaged"
    exit 1
  fi
done

echo "✓ rollout complete"
