CREATE   VIEW ebao.vw_all_ebao_workflow_tasks 
AS
SELECT assignee.real_name Assignee,
       supervisor.real_name Supervisor ,
	   TaskCTE.dynamic_fields_trimmed,
	   TaskCTE.ClaimNo,
	   TaskCTE.case_id,
	   TaskCTE.settle_id,
	   TaskCTE.TaskDefinitionKey,
	   TaskCTE.TaskRejected,
	   TaskCTE.isReject,
	   TaskCTE.ApproveDecision,
	   TaskCTE.TaskStatus,
	   TaskCTE.TaskAssigneeId,
	   TaskCTE.TaskDueTime,
	   TaskCTE.CloseDate,
	   TaskCTE.AssignDate,
	   TaskCTE.TaskOpenOrClosed,
	   TaskCTE.TaskDescription,
	   TaskCTE.TaskAmountType,
	   TaskCTE.TaskAmountCCY,
	   TaskCTE.TaskAmount,
	   TaskCTE.instance_id,
	   TaskCTE.TaskCreateTime,
	   TaskCTE.region_source
FROM 
(SELECT task.insert_time AS TaskCreateTime,
        CAST(task.dynamic_fields as varchar(4000)) dynamic_fields_trimmed,
	   	task.instance_id AS instance_id,
	   JSON_VALUE(dynamic_fields, '$.ClaimNo') AS ClaimNo,
	   JSON_VALUE(dynamic_fields, '$.CaseId') AS case_id,
	   CASE
           WHEN (JSON_VALUE(dynamic_fields, '$.BusinessId') = 'null') THEN
               0
           ELSE
       (CAST(JSON_VALUE(dynamic_fields, '$.BusinessId') AS BIGINT))
       END AS settle_id,
	   JSON_VALUE(dynamic_fields, '$.TaskDefinitionKey') AS TaskDefinitionKey,
	   JSON_VALUE(dynamic_fields, '$.TaskRejected') AS TaskRejected,
	   JSON_VALUE(dynamic_fields, '$.isReject') AS isReject,
	   JSON_VALUE(dynamic_fields, '$.ApproveDecision') AS ApproveDecision,
	   JSON_VALUE(dynamic_fields, '$.TaskStatus') AS TaskStatus,
	   CAST(REPLACE (JSON_VALUE(dynamic_fields, '$.TaskAssignee'),'pool',0)AS NUMERIC(15,0))  AS TaskAssigneeId,
	   CAST(JSON_VALUE(dynamic_fields, '$.TaskDueTime') AS DATETIME2) AS TaskDueTime,
	   CAST(JSON_VALUE(dynamic_fields, '$.CloseDate') AS DATETIME2) AS CloseDate,
	   CAST(JSON_VALUE(dynamic_fields, '$.AssignDate') AS DATETIME2) AS AssignDate,
	   CASE WHEN JSON_VALUE(dynamic_fields, '$.CloseDate') IS NULL THEN 'Open' ELSE 'Closed' END AS TaskOpenOrClosed,
	   JSON_VALUE(dynamic_fields, '$.TaskDescription') AS TaskDescription,
	   CASE 
	   WHEN JSON_VALUE(dynamic_fields, '$.TaskDefinitionKey') IN ('ClaimReserveCloseApprovalTask','ClaimReserveUpdateApprovalTask') --ClaimSalvageApprovalTask
		THEN REPLACE(SUBSTRING(JSON_VALUE(dynamic_fields, '$.TaskDescription'),1,PATINDEX('% : ___ %',JSON_VALUE(dynamic_fields, '$.TaskDescription'))),' :','')
		ELSE NULL 
	   END  AS TaskAmountType,	   
	   CASE 
	   WHEN JSON_VALUE(dynamic_fields, '$.TaskDefinitionKey') IN ('ClaimReserveCloseApprovalTask','ClaimReserveUpdateApprovalTask') --ClaimSalvageApprovalTask
	    AND PATINDEX('% : ___ %',JSON_VALUE(dynamic_fields, '$.TaskDescription')) > 0
		THEN SUBSTRING(JSON_VALUE(dynamic_fields, '$.TaskDescription'),PATINDEX('% : ___ %',JSON_VALUE(dynamic_fields, '$.TaskDescription'))+3,3)
	   WHEN 1=0 AND 
	         JSON_VALUE(dynamic_fields, '$.TaskDefinitionKey') IN ('ClaimSettlementApprovalTask','ClaimRecoveryApprovalTask' ) --ClaimSalvageApprovalTask
		THEN SUBSTRING(REPLACE(JSON_VALUE(dynamic_fields, '$.TaskDescription'),'Payee: ',''),PATINDEX('%: ___ %',REPLACE(JSON_VALUE(dynamic_fields, '$.TaskDescription'),'Payee: ',''))+2,3)
		ELSE NULL 
	   END  AS TaskAmountCCY,	   
	   CASE 
	   WHEN JSON_VALUE(dynamic_fields, '$.TaskDefinitionKey') IN ('ClaimReserveCloseApprovalTask','ClaimReserveUpdateApprovalTask') 
		AND PATINDEX('% : ___ %',JSON_VALUE(dynamic_fields, '$.TaskDescription')) > 0
		THEN REPLACE(SUBSTRING(JSON_VALUE(dynamic_fields, '$.TaskDescription'),PATINDEX('% : ___ %',JSON_VALUE(dynamic_fields, '$.TaskDescription'))+6,50),';','')
	   WHEN 1=0 AND 
			JSON_VALUE(dynamic_fields, '$.TaskDefinitionKey') IN ('ClaimSettlementApprovalTask','ClaimRecoveryApprovalTask' ) --ClaimSalvageApprovalTask
		THEN SUBSTRING(REPLACE(JSON_VALUE(dynamic_fields, '$.TaskDescription'),'Payee: ',''),PATINDEX('%: ___ %',REPLACE(JSON_VALUE(dynamic_fields, '$.TaskDescription'),'Payee: ',''))+2,3)
		ELSE NULL 
	   END  AS TaskAmount,
	   task.region_source
FROM  
AW_SRC.[eBao].vw_all_claim_t_clm_workflow_variables task
WHERE 1 = 1
      AND JSON_VALUE(dynamic_fields, '$.BusinessId') <> 'null' 
)TaskCTE
LEFT OUTER JOIN AW_SRC.[eBao].vw_all_pub_t_pub_user assignee 
             ON TaskCTE.TaskAssigneeId = assignee.[user_id] AND TaskCTE.region_source=assignee.region_source
LEFT OUTER JOIN AW_SRC.[eBao].vw_all_pub_t_pub_user supervisor 
            ON assignee.supervisor = supervisor.[user_id] AND supervisor.region_source=assignee.region_source

