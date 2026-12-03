-- Database: EIOPA
-- Schema: xpo
-- Procedure: usp_load_TBL_R180_SII_ASSETS_XPO


CREATE PROCEDURE xpo.usp_load_TBL_R180_SII_ASSETS_XPO
AS
	SET NOCOUNT ON
	SET ANSI_WARNINGS ON

	DECLARE @id INT = 0
	DECLARE @version INT = 0

	;WITH summary AS (
		SELECT ID AS ID
		FROM blackrock.awflat_solv2_qrt_summary
	)
	, xpo AS (
		SELECT DISTINCT AW_FILE_ID
			, MAX(AW_VERSION) AW_VERSION
		FROM xpo.TBL_R180_SII_ASSETS_XPO
		GROUP BY AW_FILE_ID
	)


	SELECT DISTINCT @id = ID
		, @version = COALESCE(xpo.AW_VERSION, 0) + 1
	FROM summary
		LEFT JOIN xpo
			ON summary.ID = AW_FILE_ID

	INSERT INTO xpo.TBL_R180_SII_ASSETS_XPO
		(  AW_RECORD_ID,
			 AW_FILE_ID,
			 AW_INSERT_DATETIME ,
			 AW_VERSION ,
			 AW_ACCOUNTING_PERIOD ,
			 AW_QUARTER ,
			 AW_YEAR ,
			 C013,
			 C150,
			 A254,
			 C007,
			 C010,
			 C200,
			 E100,
			 F001,
			 F003,
			 F254,
			 J301,
			 J302,
			 J303,
			 J304,
			 J305,
			 P019,
			 P029,
			 P031,
			 P032,
			 X100,
			 A001,
			 A004_fp,
			 A005,
			 A006,
			 A007,
			 A008,
			 A010,
			 A011,
			 A012,
			 A013_fp,
			 A014,
			 A015,
			 A016,
			 A017,
			 A025,
			 A027,
			 A029,
			 A034_fp,
			 --A035,
			 A036,
			 A037,
			 A038,
			 A041,
			 A050,
			 A051_fp,
			 A052,
			 A053,
			 A054_fp,
			 A055,
			 A056,
			 A058,
			 A059,
			 A060,
			 A061,
			 A062,
			 A063,
			 A070,
			 A071,
			 A072,
			 A075,
			 A083,
			 A096,
			 A099,
			 A100,
			 A101,
			 A114,
			 A157,
			 --C007,
			 C008,
			 C009,
			 --C010,
			 P011,
			 P020,
			 P040,
			 P041_fp,
			 P042,
			 P043_fp,
			 P044_fp,
			 A020,
			 A064,
			 A248,
			 O099,
			 P014,
			 A019_fp,
			 A021,
			 A022,
			 A023,
			 A024,
			 A026,
			 A030,
			 A031,
			 A032,
			 A033,
			 A039,
			 --A040,
			 A042,
			 A043,
			 A044,
			 A045,
			 A046,
			 A047,
			 A048,
			 A049,
			 A057,
			 A067,
			 A068,
			 A069,
			 A082,
			 A086,
			 A087,
			 A090,
			 A091_fp
	        )
	SELECT d.AW_ID,
		s.ID,
		GETDATE() AS AW_INSERT_DATETIME ,
		@version AS AW_VERSION ,
		CONVERT(CHAR(4), DATEPART(yyyy, s.ASOF_DATE)) + LEFT('0' + CONVERT(CHAR(2), DATEPART(mm, s.ASOF_DATE)), 2) AS AW_ACCOUNTING_PERIOD ,
		DATEPART(q, s.ASOF_DATE) AS AW_QUARTER ,
		DATEPART(yyyy, s.ASOF_DATE) AS AW_YEAR ,
		li.LineItemTypeCode AS C013,
		li.LineItemSubTypeCode AS C150,
		1 AS A254,
		d.Currency AS C007,
		d.Issuer_Country AS C010,
		REPLICATE('0',10 - LEN(CONVERT(VARCHAR,d.AW_ID))) 
			+ CONVERT(VARCHAR,d.AW_ID) 
			+ '_' + d.Security_ID  AS C200 ,
		1 AS E100,
		'AWE' AS F001,
		'' AS F003,
		1 AS F254,
		d.Cusip AS J301,
		'' AS J302,
		'' AS J303,
		'' AS J304,
		'' AS J305,
		'' AS P019,
		d.Counterparty_ID AS P029,
		'' AS P031,
		'' AS P032,
		'RSR' AS X100,
		'' AS A001,
		COALESCE(CONVERT(VARCHAR(30), cqs.credit_quality_step), '99999') AS A004_fp,
		'' AS A005,
		d.Security_ID AS A006,
		d.Security_ID_Type AS A007,
		d.Position AS A008,
		d.Issuer_Sector AS A010,
		d.Parent_Issuer_Name AS A011,
		d.CIC AS A012,
		'5' AS A013_fp,
		d.Current_Face AS A014,
		d.Market_Price AS A015,
		'' AS A016,
		0 AS A017,
		9 AS A025,
		'' AS A027,
		d.Base_Ful_MV AS A029,
		'0' AS A034_fp,
		--d.LEH_External_Rating AS A035,
		d.Ratings_Agency AS A036,
		d.Modified_Dur AS A037,
		'' AS A038,
		'' AS A041,
		d.Position AS A050,
		'' AS A051_fp,
		d.Option_Delta AS A052,
		d.Notional_Amount AS A053,
		d.Long_or_Short AS A054_fp,
		'' AS A055,
		'' AS A056,
		d.Contract_Dimension AS A058,
		d.Trigger_Value AS A059,
		'' AS A060,
		'' AS A061,
		'' AS A062,
		'Mellon' AS A063,
		'' AS A070,
		d.Maturity AS A071,
		d.Accrued_Interest AS A072,
		'' AS A075,
		'' AS A083,
		d.Market_Price AS A096,
		d.Current_Face AS A099,
		d.Unwind_Trigger AS A100,
		d.Max_Loss_Unwinding AS A101,
		d.Identification_Code AS A114,
		'' AS A157,
		--d.Currency AS C007,
		d.Swap_Pay_Leg_Cur AS C008,
		d.Swap_Receive_Leg_Cur AS C009,
		--'' AS C010,
		d.Issuer_Name AS P011,
		'' AS P020,
		d.Issuer_LEI AS P040,
		'' AS P041_fp,
		d.Ult_Issuer_LEI AS P042,
		d.Ult_Issuer_Code_Type AS P043_fp,
		'' AS P044_fp,
		0 AS A020,
		'' AS A064,
		'' AS A248,
		'' AS O099,
		'' AS P014,
		d.CIC_Asset_Category AS A019_fp,
		'' AS A021,
		'' AS A022,
		'' AS A023,
		'' AS A024,
		'' AS A026,
		'' AS A030,
		'' AS A031,
		'' AS A032,
		'' AS A033,
		d.Capital_Protection AS A039,
		--d.Collateral_Current_Balance AS A040,
		d.Callable_or_Putable AS A042,
		'' AS A043,
		d.Prepayment AS A044,
		d.Fixed_Annual AS A045,
		d.Variable_Annual AS A046,
		'' AS A047,
		d.Attachment_Point AS A048,
		d.Detachment_Point AS A049,
		'' AS A057,
		'' AS A067,
		'' AS A068,
		'' AS A069,
		'' AS A082,
		d.Structured_Product_Type AS A086,
		d.Collateral_Type AS A087,
		d.Underlying AS A090,
		'' AS A091_fp
	FROM [blackrock].[awflat_solv2_qrt_data] d
		INNER JOIN blackrock.awflat_solv2_qrt_summary s
			ON d.AW_SUMMARY_ID = s.ID
		INNER JOIN xpo.LOOKUP_LINE_ITEM li
			ON SUBSTRING(d.CIC,3,2) = li.CicCode
		LEFT JOIN xpo.LOOKUP_CREDIT_QUALITY_STEP cqs
			ON d.Ratings_Agency = cqs.agency
	WHERE s.ID = @id

	UPDATE xpo.TBL_R180_SII_ASSETS_XPO
	SET AW_IS_CURRENT = 0
		, AW_MODIFY_DATETIME = GETDATE()
	WHERE AW_IS_CURRENT = 1
	AND AW_MODIFY_DATETIME = '9999-12-31'
	AND (AW_FILE_ID != @id
		OR  AW_VERSION != @version)
