






CREATE VIEW [SSIS].[vw_LLYDS_ASSMD_UW_OriginalUnderwriter]
AS


	SELECT 
	CONVERT(VARCHAR(200),ISNULL(CONVERT(VARCHAR(200),'LR' + CONVERT(VARCHAR(10),c.lContactKey)),'-9999')) AS ORIG_UW_CD
	,CONVERT(VARCHAR(200),ISNULL(NULLIF(LTRIM(RTRIM(CASE lTypeOfContactKey WHEN 2 THEN sCompanyName ELSE sContactReference END)),''),'Uncoded')) AS ORIG_UW_NAME
	FROM dbo.Contact  c 
	LEFT JOIN dbo.ContactRole cr
	ON cr.lContactKey=c.lContactKey
	WHERE ISNULL(cr.lTypeofRoleKey,c.lTypeofMainRoleKey) = 7 ---Underwriter
	AND NOT EXISTS( SELECT 1 FROM EDW_Staging.dbo.TIRS_STG_CBE_OriginalUnderwriter stg
				WHERE stg.ORIG_UW_CD = CONVERT(VARCHAR(200),ISNULL(CONVERT(VARCHAR(200),'LR' + CONVERT(VARCHAR(10),c.lContactKey)),'-9999'))
			)





