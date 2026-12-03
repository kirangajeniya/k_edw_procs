
CREATE VIEW kalido.att_pymnt_typ
AS

--fgen payment types--
SELECT	DISTINCT 
		edw_PaymentTypeCode AS be_cd,
		edw_PaymentTypeName AS be_name
FROM	
		DM_DataStandard.fgen.PaymentType

UNION

--TIRS payment types
SELECT
       PYMNT_TYP_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,PYMNT_TYP_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.payment_types


