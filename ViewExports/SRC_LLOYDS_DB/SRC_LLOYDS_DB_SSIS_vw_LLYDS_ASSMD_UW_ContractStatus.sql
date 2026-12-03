





CREATE VIEW [SSIS].[vw_LLYDS_ASSMD_UW_ContractStatus]
AS


	SELECT 
	CONVERT(VARCHAR(200),'LR' + LTRIM(RTRIM(ESM.lEntityStateMemberKey)) ) AS CNTRCT_STATUS_CD
	,CONVERT(VARCHAR(200),ISNULL(NULLIF(LTRIM(RTRIM(ESM.sEntitySTateMember)),''),'Uncoded')) AS CNTRCT_STATUS_NAME
	FROM EntitystateMembers ESM 
	JOIN Entity E on E.lEntityStateKey = ESM.lEntitySTateKey
	WHERE E.lentityKey = 611
	AND NOT EXISTS (
						SELECT 1 FROM Edw_Staging.dbo.TIRS_STG_CBE_ContractStatus stg
						WHERE stg.CNTRCT_STATUS_CD=CONVERT(VARCHAR(200),'LR' + LTRIM(RTRIM(ESM.lEntityStateMemberKey)) )
					)










