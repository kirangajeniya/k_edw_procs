CREATE VIEW [SSIS].[vw_TIRS_ACCT_DocumentType]
AS

SELECT DOC_TYP_CD,DOC_TYP_NAME


FROM
(
	SELECT 
	LTRIM(RTRIM(doc_type_cd)) AS DOC_TYP_CD
	,ISNULL(NULLIF(LTRIM(RTRIM(doc_type_text)),''),'Uncoded') AS DOC_TYP_NAME
	,ROW_NUMBER()OVER (PARTITION BY doc_type_cd ORDER BY accts_master_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_ACCTS_MasterView 
	WHERE  LEN(ISNULL(doc_type_cd,'')) <> 0
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS DOC_TYP_CD,'Uncoded' AS DOC_TYP_NAME---default values

