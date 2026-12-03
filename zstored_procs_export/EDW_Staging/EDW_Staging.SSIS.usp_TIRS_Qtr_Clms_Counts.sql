-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_TIRS_Qtr_Clms_Counts





-- exec  [SSIS].[usp_TIRS_Qtr_Clms_Counts]
CREATE PROCEDURE [SSIS].[usp_TIRS_Qtr_Clms_Counts]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_TIRS_Qtr_Clms_Counts
* Parameters: None
*			
*  
* Purpose:	Conversion SP for d:\ETL_Staging_Scripts\TIRS_QTR_CLMS_COUNTS.sql

*Previous Comments

/* This gets counts for the various TIRS categories i.e. 

	- Traditional Casualty (incl Accident & Health) (CAS)
	- FAC (FAC)
	- International (INTL)
	- Property (PROP)
	- Specialty Casualty (SPEC)

It counts the number of Created, Open and Closed Claims
It also counts the number of {open} Aggregate (A), Regular (R), Informational (I) and Precautionary (P) Claims 
It then updates the counts table with today's date and the count for each key

*/



*              
* 
*			
* Created By: rmotiani
* Created On: 07/24/2009

   **	  28-Aug-14		tq					Fix Miami Lloyds Coverholder

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)='',
@XOL_Percent NUMERIC(8,7)

BEGIN TRY


--===========================================================================
-- EP and GP Join

IF EXISTS (SELECT * FROM EDW_PREPROD.dbo.sysobjects WHERE [name] = 'LOOKUP_TIRS_CLM_QTR_COUNTS_BASE')
drop table EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS_BASE;


SELECT *   
INTO EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS_BASE
FROM [SRC_TIRS_DB].[dbo].[EDW_CLM_Master_Totals]


IF EXISTS (SELECT * FROM EDW_PREPROD.dbo.sysobjects WHERE [name] = 'LOOKUP_TIRS_CLM_QTR_COUNTS_tmp')
drop table EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS_tmp;

-- create temp  table
select * 
into EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS_tmp
from EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS

-- create base values for each category
-- create base values for each category
INSERT INTO EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
                      (MonthDATE, CATEGORY, NBR_CREATED, NBR_CLOSED, NBR_OPEN, AGG, REG, INFO, PRE_3, PRE_1, PRE_X)
VALUES     ('01/01/1900','CAS',0,0,0,0,0,0,0,0,0)

INSERT INTO EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
                      (MonthDATE, CATEGORY, NBR_CREATED, NBR_CLOSED, NBR_OPEN, AGG, REG, INFO, PRE_3, PRE_1, PRE_X)
VALUES     ('01/01/1900','FAC',0,0,0,0,0,0,0,0,0)

INSERT INTO EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
                      (MonthDATE, CATEGORY, NBR_CREATED, NBR_CLOSED, NBR_OPEN, AGG, REG, INFO, PRE_3, PRE_1, PRE_X)
VALUES     ('01/01/1900','INTL',0,0,0,0,0,0,0,0,0)

INSERT INTO EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
                      (MonthDATE, CATEGORY, NBR_CREATED, NBR_CLOSED, NBR_OPEN, AGG, REG, INFO, PRE_3, PRE_1, PRE_X)
VALUES     ('01/01/1900','PROP',0,0,0,0,0,0,0,0,0)

INSERT INTO EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
                      (MonthDATE, CATEGORY, NBR_CREATED, NBR_CLOSED, NBR_OPEN, AGG, REG, INFO, PRE_3, PRE_1, PRE_X)
VALUES     ('01/01/1900','SPEC',0,0,0,0,0,0,0,0,0)

-- new branches 2008-09-24 

INSERT INTO EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
                      (MonthDATE, CATEGORY, NBR_CREATED, NBR_CLOSED, NBR_OPEN, AGG, REG, INFO, PRE_3, PRE_1, PRE_X)
VALUES     ('01/01/1900','NYFAC',0,0,0,0,0,0,0,0,0)

INSERT INTO EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
                      (MonthDATE, CATEGORY, NBR_CREATED, NBR_CLOSED, NBR_OPEN, AGG, REG, INFO, PRE_3, PRE_1, PRE_X)
VALUES     ('01/01/1900','NYTREATY',0,0,0,0,0,0,0,0,0)

INSERT INTO EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
                      (MonthDATE, CATEGORY, NBR_CREATED, NBR_CLOSED, NBR_OPEN, AGG, REG, INFO, PRE_3, PRE_1, PRE_X)
VALUES     ('01/01/1900','ZURICH',0,0,0,0,0,0,0,0,0)

-- new branches 2009-09-24 
INSERT INTO EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
                      (MonthDATE, CATEGORY, NBR_CREATED, NBR_CLOSED, NBR_OPEN, AGG, REG, INFO, PRE_3, PRE_1, PRE_X)
VALUES     ('01/01/1900','IPC RE',0,0,0,0,0,0,0,0,0)

-- new branches 2010-01-06 
INSERT INTO EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
                      (MonthDATE, CATEGORY, NBR_CREATED, NBR_CLOSED, NBR_OPEN, AGG, REG, INFO, PRE_3, PRE_1, PRE_X)
VALUES     ('01/01/1900','LATINAMERICA',0,0,0,0,0,0,0,0,0)

INSERT INTO EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
                      (MonthDATE, CATEGORY, NBR_CREATED, NBR_CLOSED, NBR_OPEN, AGG, REG, INFO, PRE_3, PRE_1, PRE_X)
VALUES     ('01/01/1900','SINGAPORE',0,0,0,0,0,0,0,0,0)


INSERT INTO EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
                      (MonthDATE, CATEGORY, NBR_CREATED, NBR_CLOSED, NBR_OPEN, AGG, REG, INFO, PRE_3, PRE_1, PRE_X)
VALUES     ('01/01/1900','LLOYDS',0,0,0,0,0,0,0,0,0)

INSERT INTO EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
                      (MonthDATE, CATEGORY, NBR_CREATED, NBR_CLOSED, NBR_OPEN, AGG, REG, INFO, PRE_3, PRE_1, PRE_X)
VALUES     ('01/01/1900','OPENBOX',0,0,0,0,0,0,0,0,0)

-- new branches 2012-08-21
INSERT INTO EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
                      (MonthDATE, CATEGORY, NBR_CREATED, NBR_CLOSED, NBR_OPEN, AGG, REG, INFO, PRE_3, PRE_1, PRE_X)
VALUES     ('01/01/1900','SWISSOPCO',0,0,0,0,0,0,0,0,0)

INSERT INTO EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
                      (MonthDATE, CATEGORY, NBR_CREATED, NBR_CLOSED, NBR_OPEN, AGG, REG, INFO, PRE_3, PRE_1, PRE_X)
VALUES     ('01/01/1900','LONDON',0,0,0,0,0,0,0,0,0)

INSERT INTO EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
                      (MonthDATE, CATEGORY, NBR_CREATED, NBR_CLOSED, NBR_OPEN, AGG, REG, INFO, PRE_3, PRE_1, PRE_X)
VALUES     ('01/01/1900','LABUAN',0,0,0,0,0,0,0,0,0)

INSERT INTO EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
                      (MonthDATE, CATEGORY, NBR_CREATED, NBR_CLOSED, NBR_OPEN, AGG, REG, INFO, PRE_3, PRE_1, PRE_X)
VALUES     ('01/01/1900','MIAMI',0,0,0,0,0,0,0,0,0)

INSERT INTO EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
                      (MonthDATE, CATEGORY, NBR_CREATED, NBR_CLOSED, NBR_OPEN, AGG, REG, INFO, PRE_3, PRE_1, PRE_X)
VALUES     ('01/01/1900','MIAMICOVERHOLDER',0,0,0,0,0,0,0,0,0)


-- ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Traditional Casualty
update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CREATED = (

	SELECT     COUNT(0) AS CreatedClaimsCAS 
	FROM SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals 
	where division_nm in  ('Traditional Casualty', 'Accident & Health') 
	AND rpt_ofc_nm = 'Bermuda Treaty'
)
where monthdate='01/01/1900'
and CATEGORY = 'CAS'

--SELECT     COUNT(0) AS CreatedClaimsCAS
--FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
--where     division_nm in  ('Traditional Casualty', 'Accident & Health')
--AND rpt_ofc_nm = 'Bermuda Treaty'

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CLOSED = (

SELECT     COUNT(0) AS ClosedClaimsCAS
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'C')
AND     division_nm in  ('Traditional Casualty', 'Accident & Health')
AND rpt_ofc_nm = 'Bermuda Treaty'

)
where monthdate='01/01/1900'
and CATEGORY = 'CAS'

--SELECT     COUNT(0) AS ClosedClaimsCAS
--FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
--WHERE     (status_flg = N'C')
--AND     division_nm in  ('Traditional Casualty', 'Accident & Health')
--AND rpt_ofc_nm = 'Bermuda Treaty'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_OPEN = (
	SELECT     COUNT(0) AS OpenClaimsCAS
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND     division_nm in  ('Traditional Casualty', 'Accident & Health')
	AND rpt_ofc_nm = 'Bermuda Treaty'
)
where monthdate='01/01/1900'
and CATEGORY = 'CAS'

--SELECT     COUNT(0) AS OpenClaimsCAS
--FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
--WHERE     (status_flg = N'O')
--AND     division_nm in  ('Traditional Casualty', 'Accident & Health')
--AND rpt_ofc_nm = 'Bermuda Treaty'

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set AGG = (
	SELECT     COUNT(0) AS AGGClaimsCAS
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	where     division_nm in  ('Traditional Casualty', 'Accident & Health')
	AND rpt_ofc_nm = 'Bermuda Treaty'
	and claim_type_cd='A'
	and (status_flg = N'O')
)
where monthdate='01/01/1900'
and CATEGORY = 'CAS'

--SELECT     COUNT(0) AS AGGClaimsCAS
--FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
--where     division_nm in  ('Traditional Casualty', 'Accident & Health')
--AND rpt_ofc_nm = 'Bermuda Treaty'
--and claim_type_cd='A'
--and (status_flg = N'O')

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set REG = (
	SELECT     COUNT(0) AS REGClaimsCAS
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     division_nm in  ('Traditional Casualty', 'Accident & Health')
	AND rpt_ofc_nm = 'Bermuda Treaty'
	and claim_type_cd='R'
	and (status_flg = N'O')
)
where monthdate='01/01/1900'
and CATEGORY = 'CAS'

/*
SELECT     COUNT(0) AS REGClaimsCAS
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     division_nm in  ('Traditional Casualty', 'Accident & Health')
AND rpt_ofc_nm = 'Bermuda Treaty'
and claim_type_cd='R'
and (status_flg = N'O')
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set INFO = (
	SELECT     COUNT(0) AS INFOClaimsCAS
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     division_nm in  ('Traditional Casualty', 'Accident & Health')
	AND rpt_ofc_nm = 'Bermuda Treaty'
	and claim_type_cd='I'
	and (status_flg = N'O')
)
where monthdate='01/01/1900'
and CATEGORY = 'CAS'

/*
SELECT     COUNT(0) AS INFOClaimsCAS
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     division_nm in  ('Traditional Casualty', 'Accident & Health')
AND rpt_ofc_nm = 'Bermuda Treaty'
and claim_type_cd='I'
and (status_flg = N'O')
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set PRE_1 =(
	SELECT     COUNT(0) AS PREClaimsCAS
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE      division_nm in  ('Traditional Casualty', 'Accident & Health')
	AND rpt_ofc_nm = 'Bermuda Treaty'   
	and claim_type_cd='P'
	and (status_flg = N'O')
	and PRE_MARKER='1'

),
PRE_3 =(
	SELECT     COUNT(0) AS PREClaimsCAS
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE      division_nm in  ('Traditional Casualty', 'Accident & Health')
	AND rpt_ofc_nm = 'Bermuda Treaty'   
	and claim_type_cd='P'
	and (status_flg = N'O')
	and PRE_MARKER='3'
),
PRE_X =(
	SELECT     COUNT(0) AS PREClaimsCAS
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE      division_nm in  ('Traditional Casualty', 'Accident & Health')
	AND rpt_ofc_nm = 'Bermuda Treaty'   
	and claim_type_cd='P'
	and (status_flg = N'O')
	and PRE_MARKER='X'
)
where monthdate='01/01/1900'
and CATEGORY = 'CAS'

/*
SELECT     COUNT(0) AS PREClaimsCAS
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE      division_nm in  ('Traditional Casualty', 'Accident & Health')
AND rpt_ofc_nm = 'Bermuda Treaty'   
and claim_type_cd='P'
and (status_flg = N'O')
*/


-- ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Bermuda Fac
update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CREATED = (

	SELECT     COUNT(0) AS CreatedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     rpt_ofc_nm = 'Bermuda Fac'
)
where monthdate='01/01/1900'
and CATEGORY = 'FAC'

/*
SELECT     COUNT(0) AS CreatedClaimsFAC
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     rpt_ofc_nm = 'Bermuda Fac'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CLOSED = (

	SELECT     COUNT(0) AS ClosedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'C')
	AND rpt_ofc_nm = 'Bermuda Fac'
)
where monthdate='01/01/1900'
and CATEGORY = 'FAC'

/*
SELECT     COUNT(0) AS ClosedClaimsFAC
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'C')
AND rpt_ofc_nm = 'Bermuda Fac'
*/


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_OPEN = (
	SELECT     COUNT(0) AS OpenClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Bermuda Fac'

)
where monthdate='01/01/1900'
and CATEGORY = 'FAC'

/*
SELECT     COUNT(0) AS OpenClaimsFAC
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'O')
AND rpt_ofc_nm = 'Bermuda Fac'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set AGG = (
	SELECT     COUNT(0) AS AGGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Bermuda Fac'
	and claim_type_cd='A'
	
)
where monthdate='01/01/1900'
and CATEGORY = 'FAC'
/*
SELECT     COUNT(0) AS AGGClaimsFAC
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'O')
AND rpt_ofc_nm = 'Bermuda Fac'
and claim_type_cd='A'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set REG = (
	SELECT     COUNT(0) AS REGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Bermuda Fac'
	and claim_type_cd='R'	
)
where monthdate='01/01/1900'
and CATEGORY = 'FAC'

/*
SELECT     COUNT(0) AS REGClaimsFAC
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'O')
AND rpt_ofc_nm = 'Bermuda Fac'
and claim_type_cd='R'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set INFO = (
	SELECT     COUNT(0) AS INFOClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Bermuda Fac'
	and claim_type_cd='I'	
)
where monthdate='01/01/1900'
and CATEGORY = 'FAC'

/*
SELECT     COUNT(0) AS INFOClaimsFAC
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'O')
AND rpt_ofc_nm = 'Bermuda Fac'
and claim_type_cd='I'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set PRE_1 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Bermuda Fac'
	and claim_type_cd='P'
	and PRE_MARKER='1'
),
PRE_3 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Bermuda Fac'
	and claim_type_cd='P'
	and PRE_MARKER='3'
)
,
PRE_X = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Bermuda Fac'
	and claim_type_cd='P'
	and PRE_MARKER='X'
)
where monthdate='01/01/1900'
and CATEGORY = 'FAC'

/*
SELECT     COUNT(0) AS PREClaimsFAC
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'O')
AND rpt_ofc_nm = 'Bermuda Fac'
and claim_type_cd='P'
*/

-- ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ International
update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CREATED = (
	SELECT     COUNT(0) AS CreatedClaimsINTL
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     rpt_ofc_nm = 'International'
)
where monthdate='01/01/1900'
and CATEGORY = 'INTL'

/*
SELECT     COUNT(0) AS CreatedClaimsINTL
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     rpt_ofc_nm = 'International'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CLOSED = (
	SELECT     COUNT(0) AS ClosedClaimsINTL
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'C')
	AND rpt_ofc_nm = 'International'
)
where monthdate='01/01/1900'
and CATEGORY = 'INTL'

/*
SELECT     COUNT(0) AS ClosedClaimsINTL
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'C')
AND rpt_ofc_nm = 'International'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_OPEN = (
	SELECT     COUNT(0) AS OpenClaimsINTL
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'International'
)
where monthdate='01/01/1900'
and CATEGORY = 'INTL'

/*
SELECT     COUNT(0) AS OpenClaimsINTL
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'O')
AND rpt_ofc_nm = 'International'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set AGG = (
	SELECT     COUNT(0) AS AGGClaimsINTL
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'International'
	and claim_type_cd='A'
)
where monthdate='01/01/1900'
and CATEGORY = 'INTL'

/*
SELECT     COUNT(0) AS AGGClaimsINTL
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'O')
AND rpt_ofc_nm = 'International'
and claim_type_cd='A'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set REG = (
	SELECT     COUNT(0) AS REGClaimsINTL
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'International'
	and claim_type_cd='R'
)
where monthdate='01/01/1900'
and CATEGORY = 'INTL'

/*
SELECT     COUNT(0) AS REGClaimsINTL
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'O')
AND rpt_ofc_nm = 'International'
and claim_type_cd='R'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set INFO = (
	SELECT     COUNT(0) AS INFOClaimsINTL
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'International'
	and claim_type_cd='I'
)
where monthdate='01/01/1900'
and CATEGORY = 'INTL'

/*
SELECT     COUNT(0) AS INFOClaimsINTL
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'O')
AND rpt_ofc_nm = 'International'
and claim_type_cd='I'
*/


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set PRE_1 = (
	SELECT     COUNT(0) AS PREClaimsINTL
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'International'
	and claim_type_cd='P'
	and PRE_MARKER='1'
),
PRE_3 = (
	SELECT     COUNT(0) AS PREClaimsINTL
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'International'
	and claim_type_cd='P'
	and PRE_MARKER='3'
)
,
PRE_X = (
	SELECT     COUNT(0) AS PREClaimsINTL
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'International'
	and claim_type_cd='P'
	and PRE_MARKER='X'
)
where monthdate='01/01/1900'
and CATEGORY = 'INTL'

/*
SELECT     COUNT(0) AS PREClaimsINTL
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'O')
AND rpt_ofc_nm = 'International'
and claim_type_cd='P'
*/

-- ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Property
update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CREATED = (
	SELECT     COUNT(0) AS CreatedClaimsPROP
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     division_nm = 'Property'
	and rpt_ofc_nm = 'Bermuda Treaty'
)
where monthdate='01/01/1900'
and CATEGORY = 'PROP'

/*
SELECT     COUNT(0) AS CreatedClaimsPROP
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     division_nm = 'Property'
and rpt_ofc_nm = 'Bermuda Treaty'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CLOSED = (
	SELECT     COUNT(0) AS ClosedClaimsPROP
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'C')
	AND     division_nm = 'Property'
	and rpt_ofc_nm = 'Bermuda Treaty'
)
where monthdate='01/01/1900'
and CATEGORY = 'PROP'

/*
SELECT     COUNT(0) AS ClosedClaimsPROP
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'C')
AND     division_nm = 'Property'
and rpt_ofc_nm = 'Bermuda Treaty'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_OPEN = (
	SELECT     COUNT(0) AS OpenClaimsPROP
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND     division_nm = 'Property'
	and rpt_ofc_nm = 'Bermuda Treaty'
)
where monthdate='01/01/1900'
and CATEGORY = 'PROP'

/*
SELECT     COUNT(0) AS OpenClaimsPROP
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'O')
AND     division_nm = 'Property'
and rpt_ofc_nm = 'Bermuda Treaty'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set AGG = (
	SELECT     COUNT(0) AS AGGClaimsPROP
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND     division_nm = 'Property'
	and rpt_ofc_nm = 'Bermuda Treaty'
	and claim_type_cd='A'
)
where monthdate='01/01/1900'
and CATEGORY = 'PROP'

/*
SELECT     COUNT(0) AS AGGClaimsPROP
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'O')
AND     division_nm = 'Property'
and rpt_ofc_nm = 'Bermuda Treaty'
and claim_type_cd='A'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set REG = (
	SELECT     COUNT(0) AS REGClaimsPROP
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND     division_nm = 'Property'
	and rpt_ofc_nm = 'Bermuda Treaty'
	and claim_type_cd='R'
)
where monthdate='01/01/1900'
and CATEGORY = 'PROP'

/*
SELECT     COUNT(0) AS REGClaimsPROP
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'O')
AND     division_nm = 'Property'
and rpt_ofc_nm = 'Bermuda Treaty'
and claim_type_cd='R'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set INFO = (
	SELECT     COUNT(0) AS INFOClaimsPROP
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND     division_nm = 'Property'
	and rpt_ofc_nm = 'Bermuda Treaty'
	and claim_type_cd='I'
)
where monthdate='01/01/1900'
and CATEGORY = 'PROP'

/*
SELECT     COUNT(0) AS INFOClaimsPROP
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'O')
AND     division_nm = 'Property'
and rpt_ofc_nm = 'Bermuda Treaty'
and claim_type_cd='I'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set PRE_1 = (
	SELECT     COUNT(0) AS PREClaimsPROP
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND     division_nm = 'Property'
	and rpt_ofc_nm = 'Bermuda Treaty'
	and claim_type_cd='P'
	and PRE_MARKER='1'
),
PRE_3 = (
	SELECT     COUNT(0) AS PREClaimsPROP
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND     division_nm = 'Property'
	and rpt_ofc_nm = 'Bermuda Treaty'
	and claim_type_cd='P'
	and PRE_MARKER='3'
)
,
PRE_X = (
	SELECT     COUNT(0) AS PREClaimsPROP
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND     division_nm = 'Property'
	and rpt_ofc_nm = 'Bermuda Treaty'
	and claim_type_cd='P'
	and PRE_MARKER='X'
)
where monthdate='01/01/1900'
and CATEGORY = 'PROP'

/*
SELECT     COUNT(0) AS PREClaimsPROP
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'O')
AND     division_nm = 'Property'
and rpt_ofc_nm = 'Bermuda Treaty'
and claim_type_cd='P'
*/

-- ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Specialty Cas / Specialty
update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CREATED = (
	SELECT     COUNT(0) AS CreatedClaimsSPEC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     division_nm in ( 'Specialty Casualty', 'Specialty')
	and rpt_ofc_nm = 'Bermuda Treaty'
)
where monthdate='01/01/1900'
and CATEGORY = 'SPEC'

/*
SELECT     COUNT(0) AS CreatedClaimsSPEC
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     division_nm = 'Specialty Casualty'
and rpt_ofc_nm = 'Bermuda Treaty'

SELECT     *
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     division_nm = 'Specialty Casualty'
and rpt_ofc_nm = 'Bermuda Treaty'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CLOSED = (
	SELECT     COUNT(0) AS ClosedClaimsSPEC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'C')
	AND     division_nm in ( 'Specialty Casualty', 'Specialty')
	and rpt_ofc_nm = 'Bermuda Treaty'
)
where monthdate='01/01/1900'
and CATEGORY = 'SPEC'

/*
SELECT     COUNT(0) AS ClosedClaimsSPEC
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'C')
AND     division_nm = 'Specialty Casualty'
and rpt_ofc_nm = 'Bermuda Treaty'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_OPEN = (
	SELECT     COUNT(0) AS OpenClaimsSPEC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND     division_nm in ( 'Specialty Casualty', 'Specialty')
	and rpt_ofc_nm = 'Bermuda Treaty'
)
where monthdate='01/01/1900'
and CATEGORY = 'SPEC'

/*
SELECT     COUNT(0) AS OpenClaimsSPEC
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'O')
AND     division_nm = 'Specialty Casualty'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set AGG = (
	SELECT     COUNT(0) AS AGGClaimsSPEC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND     division_nm in ( 'Specialty Casualty', 'Specialty')
	and claim_type_cd='A'
	and rpt_ofc_nm = 'Bermuda Treaty'
)
where monthdate='01/01/1900'
and CATEGORY = 'SPEC'

/*
SELECT     COUNT(0) AS AGGClaimsSPEC
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'O')
AND     division_nm = 'Specialty Casualty'
and claim_type_cd='A'
and rpt_ofc_nm = 'Bermuda Treaty'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set REG = (
	SELECT     COUNT(0) AS REGClaimsSPEC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND     division_nm in ( 'Specialty Casualty', 'Specialty')
	and claim_type_cd='R'
	and rpt_ofc_nm = 'Bermuda Treaty'
)
where monthdate='01/01/1900'
and CATEGORY = 'SPEC'

/*
SELECT     COUNT(0) AS REGClaimsSPEC
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'O')
AND     division_nm = 'Specialty Casualty'
and claim_type_cd='R'
and rpt_ofc_nm = 'Bermuda Treaty'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set INFO = (
	SELECT     COUNT(0) AS INFOClaimsSPEC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND     division_nm in ( 'Specialty Casualty', 'Specialty')
	and claim_type_cd='I'
	and rpt_ofc_nm = 'Bermuda Treaty'
)
where monthdate='01/01/1900'
and CATEGORY = 'SPEC'

/*
SELECT     COUNT(0) AS INFOClaimsSPEC
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'O')
AND     division_nm = 'Specialty Casualty'
and claim_type_cd='I'
and rpt_ofc_nm = 'Bermuda Treaty'
*/

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set PRE_1 = (
	SELECT     COUNT(0) AS PREClaimsSPEC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND     division_nm in ( 'Specialty Casualty', 'Specialty')
	and claim_type_cd='P'
	and PRE_MARKER='1'
	and rpt_ofc_nm = 'Bermuda Treaty'
),
PRE_3 = (
	SELECT     COUNT(0) AS PREClaimsSPEC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND     division_nm in ( 'Specialty Casualty', 'Specialty')
	and claim_type_cd='P'
	and PRE_MARKER='3'
	and rpt_ofc_nm = 'Bermuda Treaty'
)
,
PRE_X = (
	SELECT     COUNT(0) AS PREClaimsSPEC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND     division_nm in ( 'Specialty Casualty', 'Specialty')
	and claim_type_cd='P'
	and PRE_MARKER='X'
	and rpt_ofc_nm = 'Bermuda Treaty'
)
where monthdate='01/01/1900'
and CATEGORY = 'SPEC'

/*
SELECT     COUNT(0) AS PREClaimsSPEC
FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
WHERE     (status_flg = N'O')
AND     division_nm = 'Specialty Casualty'
and claim_type_cd='P'
and rpt_ofc_nm = 'Bermuda Treaty'
*/


-- ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ NY Fac
update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CREATED = (

	SELECT     COUNT(0) AS CreatedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     rpt_ofc_nm = 'NY Fac'
)
where monthdate='01/01/1900'
and CATEGORY = 'NYFAC'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CLOSED = (

	SELECT     COUNT(0) AS ClosedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'C')
	AND			rpt_ofc_nm = 'NY Fac'
)
where monthdate='01/01/1900'
and CATEGORY = 'NYFAC'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_OPEN = (
	SELECT     COUNT(0) AS OpenClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'NY Fac'

)
where monthdate='01/01/1900'
and CATEGORY = 'NYFAC'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set AGG = (
	SELECT     COUNT(0) AS AGGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'NY Fac'
	and claim_type_cd='A'
	
)
where monthdate='01/01/1900'
and CATEGORY = 'NYFAC'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set REG = (
	SELECT     COUNT(0) AS REGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'NY Fac'
	and claim_type_cd='R'	
)
where monthdate='01/01/1900'
and CATEGORY = 'NYFAC'

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set INFO = (
	SELECT     COUNT(0) AS INFOClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'NY Fac'
	and claim_type_cd='I'	
)
where monthdate='01/01/1900'
and CATEGORY = 'NYFAC'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set PRE_1 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'NY Fac'
	and claim_type_cd='P'
	and PRE_MARKER='1'
),
PRE_3 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'NY Fac'
	and claim_type_cd='P'
	and PRE_MARKER='3'
)
,
PRE_X = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'NY Fac'
	and claim_type_cd='P'
	and PRE_MARKER='X'
)
where monthdate='01/01/1900'
and CATEGORY = 'NYFAC'

-- ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ NYTREATY
update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CREATED = (

	SELECT     COUNT(0) AS CreatedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     rpt_ofc_nm = 'NY Treaty'
)
where monthdate='01/01/1900'
and CATEGORY = 'NYTREATY'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CLOSED = (

	SELECT     COUNT(0) AS ClosedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'C')
	AND			rpt_ofc_nm = 'NY Treaty'
)
where monthdate='01/01/1900'
and CATEGORY = 'NYTREATY'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_OPEN = (
	SELECT     COUNT(0) AS OpenClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'NY Treaty'

)
where monthdate='01/01/1900'
and CATEGORY = 'NYTREATY'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set AGG = (
	SELECT     COUNT(0) AS AGGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'NY Treaty'
	and claim_type_cd='A'
	
)
where monthdate='01/01/1900'
and CATEGORY = 'NYTREATY'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set REG = (
	SELECT     COUNT(0) AS REGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'NY Treaty'
	and claim_type_cd='R'	
)
where monthdate='01/01/1900'
and CATEGORY = 'NYTREATY'

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set INFO = (
	SELECT     COUNT(0) AS INFOClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'NY Treaty'
	and claim_type_cd='I'	
)
where monthdate='01/01/1900'
and CATEGORY = 'NYTREATY'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set PRE_1 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'NY Treaty'
	and claim_type_cd='P'
	and PRE_MARKER='1'
),
PRE_3 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'NY Treaty'
	and claim_type_cd='P'
	and PRE_MARKER='3'
)
,
PRE_X = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'NY Treaty'
	and claim_type_cd='P'
	and PRE_MARKER='X'
)
where monthdate='01/01/1900'
and CATEGORY = 'NYTREATY'

-- ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ ZURICH
update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CREATED = (

	SELECT     COUNT(0) AS CreatedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     rpt_ofc_nm = 'Zurich'
)
where monthdate='01/01/1900'
and CATEGORY = 'ZURICH'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CLOSED = (

	SELECT     COUNT(0) AS ClosedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'C')
	AND			rpt_ofc_nm = 'Zurich'
)
where monthdate='01/01/1900'
and CATEGORY = 'ZURICH'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_OPEN = (
	SELECT     COUNT(0) AS OpenClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Zurich'

)
where monthdate='01/01/1900'
and CATEGORY = 'ZURICH'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set AGG = (
	SELECT     COUNT(0) AS AGGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Zurich'
	and claim_type_cd='A'
	
)
where monthdate='01/01/1900'
and CATEGORY = 'ZURICH'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set REG = (
	SELECT     COUNT(0) AS REGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Zurich'
	and claim_type_cd='R'	
)
where monthdate='01/01/1900'
and CATEGORY = 'ZURICH'

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set INFO = (
	SELECT     COUNT(0) AS INFOClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Zurich'
	and claim_type_cd='I'	
)
where monthdate='01/01/1900'
and CATEGORY = 'ZURICH'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set PRE_1 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Zurich'
	and claim_type_cd='P'
	and PRE_MARKER='1'
),
PRE_3 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Zurich'
	and claim_type_cd='P'
	and PRE_MARKER='3'
)
,
PRE_X = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Zurich'
	and claim_type_cd='P'
	and PRE_MARKER='X'
)
where monthdate='01/01/1900'
and CATEGORY = 'ZURICH'


-- ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ IPC RE
update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CREATED = (

	SELECT     COUNT(0) AS CreatedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     rpt_ofc_nm = 'IPC RE'
)
where monthdate='01/01/1900'
and CATEGORY = 'IPC RE'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CLOSED = (

	SELECT     COUNT(0) AS ClosedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'C')
	AND			rpt_ofc_nm = 'IPC RE'
)
where monthdate='01/01/1900'
and CATEGORY = 'IPC RE'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_OPEN = (
	SELECT     COUNT(0) AS OpenClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'IPC RE'

)
where monthdate='01/01/1900'
and CATEGORY = 'IPC RE'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set AGG = (
	SELECT     COUNT(0) AS AGGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'IPC RE'
	and claim_type_cd='A'
	
)
where monthdate='01/01/1900'
and CATEGORY = 'IPC RE'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set REG = (
	SELECT     COUNT(0) AS REGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'IPC RE'
	and claim_type_cd='R'	
)
where monthdate='01/01/1900'
and CATEGORY = 'IPC RE'

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set INFO = (
	SELECT     COUNT(0) AS INFOClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'IPC RE'
	and claim_type_cd='I'	
)
where monthdate='01/01/1900'
and CATEGORY = 'IPC RE'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set PRE_1 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'IPC RE'
	and claim_type_cd='P'
	and PRE_MARKER='1'
),
PRE_3 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'IPC RE'
	and claim_type_cd='P'
	and PRE_MARKER='3'
)
,
PRE_X = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'IPC RE'
	and claim_type_cd='P'
	and PRE_MARKER='X'
)
where monthdate='01/01/1900'
and CATEGORY = 'IPC RE'



-- xxxxxx
-- ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ LATINAMERICA
update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CREATED = (

	SELECT     COUNT(0) AS CreatedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     rpt_ofc_nm = 'Latin America'
)
where monthdate='01/01/1900'
and CATEGORY = 'LATINAMERICA'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CLOSED = (

	SELECT     COUNT(0) AS ClosedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'C')
	and     rpt_ofc_nm = 'Latin America'
)
where monthdate='01/01/1900'
and CATEGORY = 'LATINAMERICA'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_OPEN = (
	SELECT     COUNT(0) AS OpenClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND			rpt_ofc_nm = 'Latin America'

)
where monthdate='01/01/1900'
and CATEGORY = 'LATINAMERICA'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set AGG = (
	SELECT     COUNT(0) AS AGGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Latin America'
	and claim_type_cd='A'
	
)
where monthdate='01/01/1900'
and CATEGORY = 'LATINAMERICA'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set REG = (
	SELECT     COUNT(0) AS REGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Latin America'
	and claim_type_cd='R'	
)
where monthdate='01/01/1900'
and CATEGORY = 'LATINAMERICA'

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set INFO = (
	SELECT     COUNT(0) AS INFOClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Latin America'
	and claim_type_cd='I'	
)
where monthdate='01/01/1900'
and CATEGORY = 'LATINAMERICA'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set PRE_1 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Latin America'
	and claim_type_cd='P'
	and PRE_MARKER='1'
),
PRE_3 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Latin America'
	and claim_type_cd='P'
	and PRE_MARKER='3'
)
,
PRE_X = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Latin America'
	and claim_type_cd='P'
	and PRE_MARKER='X'
)
where monthdate='01/01/1900'
and CATEGORY = 'LATINAMERICA'

-- ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Singapore
update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CREATED = (

	SELECT     COUNT(0) AS CreatedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     rpt_ofc_nm = 'Singapore'
)
where monthdate='01/01/1900'
and CATEGORY = 'Singapore'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CLOSED = (

	SELECT     COUNT(0) AS ClosedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'C')
	and     rpt_ofc_nm = 'Singapore'
)
where monthdate='01/01/1900'
and CATEGORY = 'Singapore'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_OPEN = (
	SELECT     COUNT(0) AS OpenClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND			rpt_ofc_nm = 'Singapore'

)
where monthdate='01/01/1900'
and CATEGORY = 'Singapore'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set AGG = (
	SELECT     COUNT(0) AS AGGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Singapore'
	and claim_type_cd='A'
	
)
where monthdate='01/01/1900'
and CATEGORY = 'Singapore'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set REG = (
	SELECT     COUNT(0) AS REGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Singapore'
	and claim_type_cd='R'	
)
where monthdate='01/01/1900'
and CATEGORY = 'Singapore'

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set INFO = (
	SELECT     COUNT(0) AS INFOClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Singapore'
	and claim_type_cd='I'	
)
where monthdate='01/01/1900'
and CATEGORY = 'Singapore'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set PRE_1 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Singapore'
	and claim_type_cd='P'
	and PRE_MARKER='1'
),
PRE_3 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Singapore'
	and claim_type_cd='P'
	and PRE_MARKER='3'
)
,
PRE_X = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Singapore'
	and claim_type_cd='P'
	and PRE_MARKER='X'
)
where monthdate='01/01/1900'
and CATEGORY = 'Singapore'

-- ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Lloyds
update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CREATED = (

	SELECT     COUNT(0) AS CreatedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     rpt_ofc_nm = 'Lloyds'
)
where monthdate='01/01/1900'
and CATEGORY = 'Lloyds'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CLOSED = (

	SELECT     COUNT(0) AS ClosedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'C')
	and     rpt_ofc_nm = 'Lloyds'
)
where monthdate='01/01/1900'
and CATEGORY = 'Lloyds'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_OPEN = (
	SELECT     COUNT(0) AS OpenClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND			rpt_ofc_nm = 'Lloyds'

)
where monthdate='01/01/1900'
and CATEGORY = 'Lloyds'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set AGG = (
	SELECT     COUNT(0) AS AGGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Lloyds'
	and claim_type_cd='A'
	
)
where monthdate='01/01/1900'
and CATEGORY = 'Lloyds'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set REG = (
	SELECT     COUNT(0) AS REGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Lloyds'
	and claim_type_cd='R'	
)
where monthdate='01/01/1900'
and CATEGORY = 'Lloyds'

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set INFO = (
	SELECT     COUNT(0) AS INFOClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Lloyds'
	and claim_type_cd='I'	
)
where monthdate='01/01/1900'
and CATEGORY = 'Lloyds'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set PRE_1 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Lloyds'
	and claim_type_cd='P'
	and PRE_MARKER='1'
),
PRE_3 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Lloyds'
	and claim_type_cd='P'
	and PRE_MARKER='3'
)
,
PRE_X = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Lloyds'
	and claim_type_cd='P'
	and PRE_MARKER='X'
)
where monthdate='01/01/1900'
and CATEGORY = 'Lloyds'
-- end Lloyds

-- ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ SwissOpCo
update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CREATED = (

	SELECT     COUNT(0) AS CreatedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     rpt_ofc_nm = 'Swiss Operating Co.'
)
where monthdate='01/01/1900'
and CATEGORY = 'SWISSOPCO'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CLOSED = (

	SELECT     COUNT(0) AS ClosedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'C')
	and     rpt_ofc_nm = 'Swiss Operating Co.'
)
where monthdate='01/01/1900'
and CATEGORY = 'SWISSOPCO'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_OPEN = (
	SELECT     COUNT(0) AS OpenClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND			rpt_ofc_nm = 'Swiss Operating Co.'

)
where monthdate='01/01/1900'
and CATEGORY = 'SWISSOPCO'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set AGG = (
	SELECT     COUNT(0) AS AGGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Swiss Operating Co.'
	and claim_type_cd='A'
	
)
where monthdate='01/01/1900'
and CATEGORY = 'SWISSOPCO'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set REG = (
	SELECT     COUNT(0) AS REGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Swiss Operating Co.'
	and claim_type_cd='R'	
)
where monthdate='01/01/1900'
and CATEGORY = 'SWISSOPCO'

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set INFO = (
	SELECT     COUNT(0) AS INFOClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Swiss Operating Co.'
	and claim_type_cd='I'	
)
where monthdate='01/01/1900'
and CATEGORY = 'SWISSOPCO'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set PRE_1 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Swiss Operating Co.'
	and claim_type_cd='P'
	and PRE_MARKER='1'
),
PRE_3 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Swiss Operating Co.'
	and claim_type_cd='P'
	and PRE_MARKER='3'
)
,
PRE_X = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Swiss Operating Co.'
	and claim_type_cd='P'
	and PRE_MARKER='X'
)
where monthdate='01/01/1900'
and CATEGORY = 'SWISSOPCO'
-- end SwissOpCo

-- ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ MIAMICOVERHOLDER
update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CREATED = (

	SELECT     COUNT(0) AS CreatedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     rpt_ofc_nm = 'Miami Lloyds Coverholder'
)
where monthdate='01/01/1900'
and CATEGORY = 'MIAMICOVERHOLDER'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CLOSED = (

	SELECT     COUNT(0) AS ClosedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'C')
	and     rpt_ofc_nm = 'Miami Lloyds Coverholder'
)
where monthdate='01/01/1900'
and CATEGORY = 'MIAMICOVERHOLDER'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_OPEN = (
	SELECT     COUNT(0) AS OpenClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND			rpt_ofc_nm = 'Miami Lloyds Coverholder'

)
where monthdate='01/01/1900'
and CATEGORY = 'MIAMICOVERHOLDER'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set AGG = (
	SELECT     COUNT(0) AS AGGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Miami Lloyds Coverholder'
	and claim_type_cd='A'
	
)
where monthdate='01/01/1900'
and CATEGORY = 'MIAMICOVERHOLDER'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set REG = (
	SELECT     COUNT(0) AS REGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Miami Lloyds Coverholder'
	and claim_type_cd='R'	
)
where monthdate='01/01/1900'
and CATEGORY = 'MIAMICOVERHOLDER'

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set INFO = (
	SELECT     COUNT(0) AS INFOClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Miami Lloyds Coverholder'
	and claim_type_cd='I'	
)
where monthdate='01/01/1900'
and CATEGORY = 'MIAMICOVERHOLDER'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set PRE_1 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Miami Lloyds Coverholder'
	and claim_type_cd='P'
	and PRE_MARKER='1'
),
PRE_3 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Miami Lloyds Coverholder'
	and claim_type_cd='P'
	and PRE_MARKER='3'
)
,
PRE_X = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Miami Lloyds Coverholder'
	and claim_type_cd='P'
	and PRE_MARKER='X'
)
where monthdate='01/01/1900'
and CATEGORY = 'MIAMICOVERHOLDER'
-- end MIAMICOVERHOLDER
-- ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ MIAMI
update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CREATED = (

	SELECT     COUNT(0) AS CreatedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     rpt_ofc_nm = 'Miami'
)
where monthdate='01/01/1900'
and CATEGORY = 'MIAMI'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CLOSED = (

	SELECT     COUNT(0) AS ClosedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'C')
	and     rpt_ofc_nm = 'Miami'
)
where monthdate='01/01/1900'
and CATEGORY = 'MIAMI'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_OPEN = (
	SELECT     COUNT(0) AS OpenClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND			rpt_ofc_nm = 'Miami'

)
where monthdate='01/01/1900'
and CATEGORY = 'MIAMI'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set AGG = (
	SELECT     COUNT(0) AS AGGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Miami'
	and claim_type_cd='A'
	
)
where monthdate='01/01/1900'
and CATEGORY = 'MIAMI'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set REG = (
	SELECT     COUNT(0) AS REGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Miami'
	and claim_type_cd='R'	
)
where monthdate='01/01/1900'
and CATEGORY = 'MIAMI'

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set INFO = (
	SELECT     COUNT(0) AS INFOClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Miami'
	and claim_type_cd='I'	
)
where monthdate='01/01/1900'
and CATEGORY = 'MIAMI'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set PRE_1 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Miami'
	and claim_type_cd='P'
	and PRE_MARKER='1'
),
PRE_3 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Miami'
	and claim_type_cd='P'
	and PRE_MARKER='3'
)
,
PRE_X = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Miami'
	and claim_type_cd='P'
	and PRE_MARKER='X'
)
where monthdate='01/01/1900'
and CATEGORY = 'MIAMI'
-- end MIAMI

-- ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ LONDON
update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CREATED = (

	SELECT     COUNT(0) AS CreatedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     rpt_ofc_nm = 'London'
)
where monthdate='01/01/1900'
and CATEGORY = 'LONDON'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CLOSED = (

	SELECT     COUNT(0) AS ClosedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'C')
	and     rpt_ofc_nm = 'London'
)
where monthdate='01/01/1900'
and CATEGORY = 'LONDON'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_OPEN = (
	SELECT     COUNT(0) AS OpenClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND			rpt_ofc_nm = 'London'

)
where monthdate='01/01/1900'
and CATEGORY = 'LONDON'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set AGG = (
	SELECT     COUNT(0) AS AGGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'London'
	and claim_type_cd='A'
	
)
where monthdate='01/01/1900'
and CATEGORY = 'LONDON'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set REG = (
	SELECT     COUNT(0) AS REGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'London'
	and claim_type_cd='R'	
)
where monthdate='01/01/1900'
and CATEGORY = 'LONDON'

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set INFO = (
	SELECT     COUNT(0) AS INFOClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'London'
	and claim_type_cd='I'	
)
where monthdate='01/01/1900'
and CATEGORY = 'LONDON'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set PRE_1 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'London'
	and claim_type_cd='P'
	and PRE_MARKER='1'
),
PRE_3 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'London'
	and claim_type_cd='P'
	and PRE_MARKER='3'
)
,
PRE_X = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'London'
	and claim_type_cd='P'
	and PRE_MARKER='X'
)
where monthdate='01/01/1900'
and CATEGORY = 'LONDON'
-- end LONDON

-- ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ LABUAN
update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CREATED = (

	SELECT     COUNT(0) AS CreatedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     rpt_ofc_nm = 'Labuan'
)
where monthdate='01/01/1900'
and CATEGORY = 'LABUAN'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_CLOSED = (

	SELECT     COUNT(0) AS ClosedClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'C')
	and     rpt_ofc_nm = 'Labuan'
)
where monthdate='01/01/1900'
and CATEGORY = 'LABUAN'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set NBR_OPEN = (
	SELECT     COUNT(0) AS OpenClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND			rpt_ofc_nm = 'Labuan'

)
where monthdate='01/01/1900'
and CATEGORY = 'LABUAN'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set AGG = (
	SELECT     COUNT(0) AS AGGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Labuan'
	and claim_type_cd='A'
	
)
where monthdate='01/01/1900'
and CATEGORY = 'LABUAN'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set REG = (
	SELECT     COUNT(0) AS REGClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Labuan'
	and claim_type_cd='R'	
)
where monthdate='01/01/1900'
and CATEGORY = 'LABUAN'

update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set INFO = (
	SELECT     COUNT(0) AS INFOClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Labuan'
	and claim_type_cd='I'	
)
where monthdate='01/01/1900'
and CATEGORY = 'LABUAN'


update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set PRE_1 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Labuan'
	and claim_type_cd='P'
	and PRE_MARKER='1'
),
PRE_3 = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Labuan'
	and claim_type_cd='P'
	and PRE_MARKER='3'
)
,
PRE_X = (
	SELECT     COUNT(0) AS PREClaimsFAC
	FROM         SRC_TIRS_DB.dbo.EDW_CLM_Master_Totals
	WHERE     (status_flg = N'O')
	AND rpt_ofc_nm = 'Labuan'
	and claim_type_cd='P'
	and PRE_MARKER='X'
)
where monthdate='01/01/1900'
and CATEGORY = 'LABUAN'
-- end LABUAN






-- update dates
update EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
set MonthDate = (select EDW_Staging.dbo.getFormattedDateNoTime(getdate()-1))
where monthdate='01/01/1900'


/* 30 Apr
	Created		Closed		Open	AGG	REG	INFO	PRE3	PRE1
CAS 	1,472 		784 		688 	0 	31 	207 	192 	257 
FAC 	530 		273 		257 	0 	38 	0 	125 	94 
INTL 	139 		33 		106 	0 	23 	23 	31 	29 
PROP 	1,287 		814 		473 	1 	205 	70 	146 	51 
SPEC 	2,316 		1,150 		1,166 	23 	181 	250 	494 	217 

select * from EDW_PREPROD.dbo.LOOKUP_TIRS_CLM_QTR_COUNTS
order by monthdate desc
*/


END TRY



BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END















