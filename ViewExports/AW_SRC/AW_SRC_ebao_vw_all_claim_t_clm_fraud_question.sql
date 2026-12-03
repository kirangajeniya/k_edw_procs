--view
CREATE   VIEW ebao.vw_all_claim_t_clm_fraud_question
AS

SELECT 
     [question_code]
     ,[question_name]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([question_name], 4000)) AS [question_name_trimmed]
FROM [AW_SRC].[ebao].[claim_t_clm_fraud_question]
union all
SELECT 
     [question_code]
     ,[question_name]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([question_name], 4000)) AS [question_name_trimmed]
FROM [AW_SRC].[ebao_na].[claim_t_clm_fraud_question]



