





CREATE VIEW [SSIS].[vw_LLYDS_ASSMD_UW_CurrentUnderwriter]
AS


	SELECT 
	CONVERT(VARCHAR(200),ISNULL(CONVERT(VARCHAR(200),'LR' + CONVERT(VARCHAR(10),c.lContactKey)),'-9999')) AS CUR_UW_CD
	,CONVERT(VARCHAR(200),ISNULL(NULLIF(LTRIM(RTRIM(CASE lTypeOfContactKey WHEN 2 THEN sCompanyName ELSE sContactReference END)),''),'Uncoded')) AS CUR_UW_NAME
	FROM dbo.Contact  c 
	LEFT JOIN dbo.ContactRole cr
	ON cr.lContactKey=c.lContactKey
	WHERE ISNULL(cr.lTypeofRoleKey,c.lTypeofMainRoleKey) = 7 ---Underwriter
	AND NOT EXISTS( SELECT 1 FROM EDW_Staging.dbo.TIRS_STG_CBE_CurrentUnderwriter stg
				WHERE stg.CUR_UW_CD = CONVERT(VARCHAR(200),ISNULL(CONVERT(VARCHAR(200),'LR' + CONVERT(VARCHAR(10),c.lContactKey)),'-9999'))
			)




