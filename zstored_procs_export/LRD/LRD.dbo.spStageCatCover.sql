-- Database: LRD
-- Schema: dbo
-- Procedure: spStageCatCover


CREATE PROCEDURE dbo.spStageCatCover
	--@ReportingYear INT
AS 

BEGIN

TRUNCATE TABLE stgEDW.CatCover

INSERT INTO LRD.stgEDW.CatCover
        ( accnt_CODE ,
          PERIOD ,
          ReportingYear ,
          L01 ,
          L02 ,
          l03 ,
          L04 ,
          L06 ,
		  l07,
          accidentyear ,
          AMOUNT ,
          --AddDate ,
          Active ,
          AdjustmentType
        )

(
 --PAID CAT COVER
	SELECT RTRIM(accnt_CODE) accnt_CODE, PERIOD, LEFT(period,4) PeriodYear,RTRIM(ANAL_T0) L01, RTRIM(anal_t1) l02,RTRIM(anal_t2) l03, RTRIM(anal_t3) AS l04,RTRIM(anal_t5) AS l06,RTRIM(anal_t6) AS l07, RTRIM(LEFT(anal_t3,4))  AS accidentyear,   SUM(AMOUNT)AMOUNT ,/*GETDATE(),*/1, '' adjustmenttype
	FROM AW_SRC.sun.FRG_A_SALFLDG
	WHERE 1=1
	AND accnt_Code IN('50302','50402')
	GROUP BY accnt_CODE,PERIOD, LEFT(period,4) ,  anal_t3,anal_t2 ,anal_t1, ANAL_T0, ANAL_T5,ANAL_T6
UNION ALL
-- IBNR CAT COVER
	SELECT RTRIM(accnt_CODE) accnt_CODE, PERIOD, LEFT(period,4) PeriodYear,RTRIM(ANAL_T0) L01, RTRIM(anal_t1) l02,RTRIM(anal_t2) l03, RTRIM(anal_t3) AS l04,RTRIM(anal_t5) AS l06,RTRIM(anal_t6) AS l07, RTRIM(LEFT(anal_t3,4))  AS accidentyear,   SUM(AMOUNT)AMOUNT ,/*GETDATE(),*/1, '' adjustmenttype
	FROM AW_SRC.sun.FRG_A_SALFLDG
	WHERE 1=1
	AND ACCNT_CODE IN ('14802', '14902') -- balance sheet
	GROUP BY accnt_CODE,PERIOD, LEFT(period,4) ,  anal_t3,anal_t2 ,anal_t1, ANAL_T0, ANAL_T5,ANAL_T6
UNION ALL
--
-- ASIAPAC and additional account codes from Benoit 2020-02-26
--
-- Ceded Paid
	SELECT RTRIM(accnt_CODE) accnt_CODE, PERIOD, LEFT(period,4) PeriodYear,RTRIM(ANAL_T0) L01, RTRIM(anal_t1) L02,RTRIM(anal_t2) L03, 
	RTRIM(anal_t3) AS L04,RTRIM(anal_t5) AS l06,RTRIM(anal_t6) AS l07, RTRIM(LEFT(anal_t3,4))  AS accidentyear,   SUM(AMOUNT)AMOUNT ,/*GETDATE(),*/1, '' adjustmenttype
	FROM AW_SRC.sun.FRG_A_SALFLDG
	WHERE 1=1
	AND accnt_Code IN('50401','50403','50451')
	AND LEFT(anal_t1,1)='R'
	GROUP BY accnt_CODE,PERIOD, LEFT(period,4) ,  anal_t3,anal_t2 ,anal_t1, ANAL_T0, ANAL_T5,ANAL_T6
UNION ALL
-- Ceded OSLR
	SELECT RTRIM(accnt_CODE) accnt_CODE, PERIOD, LEFT(period,4) PeriodYear,RTRIM(ANAL_T0) L01, RTRIM(anal_t1) L02,RTRIM(anal_t2) L03, 
	RTRIM(anal_t3) AS L04,RTRIM(anal_t5) AS l06,RTRIM(anal_t6) AS l07, RTRIM(LEFT(anal_t3,4))  AS accidentyear,   SUM(AMOUNT)AMOUNT ,/*GETDATE(),*/1, '' adjustmenttype
	FROM AW_SRC.sun.FRG_A_SALFLDG
	WHERE 1=1
	AND accnt_Code IN('14701','14751')
	AND LEFT(anal_t1,1)='R'
	GROUP BY accnt_CODE,PERIOD, LEFT(period,4) ,  anal_t3,anal_t2 ,anal_t1, ANAL_T0, ANAL_T5,ANAL_T6
UNION ALL
	-- Ceded IBNR
	SELECT RTRIM(accnt_CODE) accnt_CODE, PERIOD, LEFT(period,4) PeriodYear,RTRIM(ANAL_T0) L01, RTRIM(anal_t1) L02,RTRIM(anal_t2) L03, 
	RTRIM(anal_t3) AS L04,RTRIM(anal_t5) AS l06,RTRIM(anal_t6) AS l07, RTRIM(LEFT(anal_t3,4))  AS accidentyear,   SUM(AMOUNT)AMOUNT ,/*GETDATE(),*/1, '' adjustmenttype
	FROM AW_SRC.sun.FRG_A_SALFLDG
	WHERE 1=1
	AND accnt_Code IN('14901','14903')
	AND LEFT(anal_t1,1)='R'
	GROUP BY accnt_CODE,PERIOD, LEFT(period,4) ,  anal_t3,anal_t2 ,anal_t1, ANAL_T0, ANAL_T5,ANAL_T6
)
 EXCEPT
 SELECT  accnt_CODE ,
          PERIOD ,
          ReportingYear ,
          L01 ,
          L02 ,
          l03 ,
          L04 ,
          L06 ,
		  L07 ,
          accidentyear ,
          AMOUNT ,
         -- AddDate ,
          Active ,
          AdjustmentType
		  FROM 
LRD.stgEDW.CatCover


end