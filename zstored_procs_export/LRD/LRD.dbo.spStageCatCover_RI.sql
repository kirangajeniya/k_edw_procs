-- Database: LRD
-- Schema: dbo
-- Procedure: spStageCatCover_RI


CREATE PROCEDURE dbo.spStageCatCover_RI
AS 

BEGIN

TRUNCATE TABLE stgEDW.CatCover_RI

INSERT INTO LRD.stgEDW.CatCover_RI
(
    accnt_CODE,
    PERIOD,
    ReportingYear,
    L01,
    L02,
    l03,
    L04,
    L06,
    L07,
    accidentyear,
    PaidLossRetroCeded,
    PaidLossRetroCatCover,
    PaidLossRetroXOL,
    PaidLaeRetro,
    ReinsuranceRecoverableRetroIbnr,
    ReinsuranceRecoverableRetroIbnrCatCover,
    ReinsuranceRecoverableRetroIbnrXol,
    ReinsuranceRecoverableRetroReserveLae,
    ReinsuranceRecoverableRetroReserveOSLR,
    AddDate,
    AdjustmentType
)
SELECT 
    RTRIM(accnt_CODE) AS accnt_CODE,
    PERIOD,
    LEFT(PERIOD,4) AS ReportingYear,
    RTRIM(ANAL_T0) AS L01,
    RTRIM(anal_t1) AS L02,
    RTRIM(anal_t2) AS l03,
    RTRIM(anal_t3) AS L04,
    RTRIM(anal_t5) AS L06,
    RTRIM(anal_t6) AS l07,
    RTRIM(LEFT(anal_t3,4))  AS accidentyear,
	SUM(CASE ACCNT_CODE WHEN '50401' THEN -1 * AMOUNT ELSE 0 END) as PaidLossRetroCeded,
	SUM(CASE ACCNT_CODE WHEN '50402' THEN -1 * AMOUNT ELSE 0 END) as PaidLossRetroCatCover,
	SUM(CASE ACCNT_CODE WHEN '50403' THEN -1 * AMOUNT ELSE 0 END) as PaidLossRetroXOL,
	SUM(CASE ACCNT_CODE WHEN '50451' THEN -1 * AMOUNT ELSE 0 END) as PaidLaeRetro,
	SUM(CASE ACCNT_CODE WHEN '14901' THEN  AMOUNT ELSE 0 END) as ReinsuranceRecoverableRetroIbnr,
	SUM(CASE ACCNT_CODE WHEN '14902' THEN  AMOUNT ELSE 0 END) as ReinsuranceRecoverableRetroIbnrCatCover,
	SUM(CASE ACCNT_CODE WHEN '14903' THEN  AMOUNT ELSE 0 END) as ReinsuranceRecoverableRetroIbnrXol,
	SUM(CASE ACCNT_CODE WHEN '14751' THEN  AMOUNT ELSE 0 END) as ReinsuranceRecoverableRetroReserveLae,
	SUM(CASE ACCNT_CODE WHEN '14701' THEN  AMOUNT ELSE 0 END) as ReinsuranceRecoverableRetroReserveOSLR,
    GETDATE() as AddDate,
    CASE RTRIM(ACCNT_CODE)
		WHEN '50401' THEN 'PAID'
		WHEN '50402' THEN 'PAID'
		WHEN '50403' THEN 'PAID'
		WHEN '50451' THEN 'PAID'
		WHEN '14901' THEN 'IBNR'
		WHEN '14902' THEN 'IBNR'
		WHEN '14903' THEN 'IBNR'
		WHEN '14751' THEN 'OSLR'
		WHEN '14701' THEN 'OSLR'
		END 
	AS AdjustmentType
FROM 
	AW_SRC.sun.FRG_A_SALFLDG
WHERE
	ACCNT_CODE IN ('50401','50403','50451','14901','14902','14903','14751','14701','50402')
GROUP BY 
    RTRIM(accnt_CODE) ,
    PERIOD,
    LEFT(PERIOD,4) ,
    RTRIM(ANAL_T0),
    RTRIM(anal_t1),
    RTRIM(anal_t2),
    RTRIM(anal_t3),
    RTRIM(anal_t5),
    RTRIM(anal_t6),
    RTRIM(LEFT(anal_t3,4)),
    CASE RTRIM(ACCNT_CODE)
		WHEN '50401' THEN 'PAID'
		WHEN '50402' THEN 'PAID'
		WHEN '50403' THEN 'PAID'
		WHEN '50451' THEN 'PAID'
		WHEN '14901' THEN 'IBNR'
		WHEN '14902' THEN 'IBNR'
		WHEN '14903' THEN 'IBNR'
		WHEN '14751' THEN 'OSLR'
		WHEN '14701' THEN 'OSLR'
	END 




end