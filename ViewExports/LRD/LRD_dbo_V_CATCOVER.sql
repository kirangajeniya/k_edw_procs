

CREATE VIEW V_CATCOVER
AS 

WITH data AS (
SELECT 	  IIF([accnt_CODE] IN ('50302','50402 '),'PAID','IBNR' ) CATCOVERTYPE
		  ,[PERIOD]
		  ,[ReportingYear]
		  ,[L01]
		  ,[L02]
		  ,[L03]
		  ,[L04]
		  ,[L06]
		  ,[L07]
		  ,[accidentyear]
		  ,SUM(IIF([accnt_CODE] IN ('50302','50402 '),-a.AMOUNT,a.AMOUNT )) Amount

 FROM (
	SELECT 
			[accnt_CODE]
		  ,[PERIOD]
		  ,[ReportingYear]
		  ,[L01]
		  ,[L02]
		  ,[l03]
		  ,[L04]
		  ,[L06]
		  ,[L07]
		  ,[accidentyear]
		  ,[AMOUNT]
		  ,[AddDate]
		  ,[AdjustmentType]  FROM LRD.stgEDW.CATCOVER WHERE Active=1
	UNION ALL 
	SELECT   [accnt_CODE]
		  ,[PERIOD]
		  ,[ReportingYear]
		  ,[L01]
		  ,[L02]
		  ,[l03]
		  ,[L04]
		  ,[L06]
		  ,[L07]
		  ,[accidentyear]
		  ,[AMOUNT]
		  ,[AddDate]
		  ,[AdjustmentType] FROM LRD.stgEDW.CatCoverAdjustments WHERE Active=1
) a
GROUP BY IIF([accnt_CODE] IN ('50302','50402 '),'PAID','IBNR' ) 
		  ,[PERIOD]
		  ,[ReportingYear]
		  ,[L01]
		  ,[L02]
		  ,[l03]
		  ,[L04]
		  ,[L06]
		  ,[L07]
		  ,[accidentyear]
HAVING SUM(IIF([accnt_CODE] IN ('50302','50402 '),-a.AMOUNT,a.AMOUNT )) <> 0
)

,allyears AS (
SELECT DISTINCT CAST(D.ReportingYear AS CHAR(4)) D_year FROM data D WHERE ISNULL(ReportingYear,'') <> ''
UNION
SELECT DISTINCT D.accidentyear D_year FROM DATA d WHERE  ISNULL(accidentyear,'') <> ''
)


,tally AS (

SELECT DISTINCT D.D_year ReportingYear
, D2.D_year AS accidentyear FROM allyears D
CROSS JOIN allyears D2
)


, distinctData AS (
  SELECT DISTINCT IIF([accnt_CODE] IN ('50302','50402 '),'PAID','IBNR' ) CATCOVERTYPE
		  ,[PERIOD]
		  --, [ReportingYear]
		  ,[L01]
		  ,[L02]
		  ,[L03]
		  --,  AS [L04]
		  ,[L06]
		  ,[L07]
		  --,[accidentyear]
		  FROM  LRD.stgEDW.CATCOVER WHERE Active=1
		  )

 

,missingzeroes AS (
 SELECT distinct D.CATCOVERTYPE,cast (T.ReportingYear AS CHAR(4))+'001' AS Period,T.ReportingYear,l01,l02,l03,l06,L07,T.accidentyear 
 FROM distinctData D CROSS JOIN tally T  WHERE 1=1
  AND t.accidentyear<= T.ReportingYear
 EXCEPT
 SELECT  D.CATCOVERTYPE,cast (D.ReportingYear AS CHAR(4))+'001' AS Period,ReportingYear,l01,l02,l03,l06,L07,accidentyear FROM data D 
 )

 SELECT 
 CATCOVERTYPE,	PERIOD,	ReportingYear,	L01,	L02,	L03,	L04,	L06,	l07,	NULLIF(accidentyear,'') accidentyear,	Amount
  FROM data
 UNION ALL 
  SELECT 
 CATCOVERTYPE,	PERIOD,	ReportingYear,	L01,	L02,	L03,	CAST(accidentyear AS VARCHAR(20)) AS L04,	L06,	l07,	accidentyear,	0
  FROM missingzeroes


