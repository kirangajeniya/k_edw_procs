-- Database: ETL
-- Schema: dbo
-- Procedure: usp_email_eBao_NA_AuditSummary


CREATE   PROCEDURE [dbo].[usp_email_eBao_NA_AuditSummary]
AS
   /******************************************************************************   
 * NAME:	usp_email_eBao_NA_AuditSummary
 * AUTHOR:	Sonal Pathak                       
 * DATE:    Oct 9, 2024                                               
 *                                                                                
 * DESCRIPTION:		This procedure reports on the audit values from the source, staging, and target environments for eBao NA
								                                                                                                                                        
 * Modification History:
 *
 * Date        Author                  Story/Ticket         Description
 * ________________________________________________________________________________________________________________________________________________
 * 10/09/2024  Sonal Pathak            CDPNA-74             Procedure Created

 *******************************************************************************************************************************************/  


SET NOCOUNT ON; 
   
--audits to check against source system values
drop table if exists #report

;WITH payments AS
(
	SELECT
		SETTLE.region_source,
   		SETTLE.CASE_ID ,
		SETTLE_ITEM.ITEM_ID,
		SUM( SETTLE_ITEM.SETTLE_AMOUNT+ISNULL(SETTLE_ITEM.gst_payable,0)+ISNULL(SETTLE_ITEM.gst_recoverable,0)) AS PAYMENT_AMOUNT,
		SUM(SETTLE_ITEM.LOCAL_SETTLE_AMOUNT + ISNULL(SETTLE_ITEM.gst_payable * SETTLE_ITEM.local_exchange_rate,0)
									+ISNULL(SETTLE_ITEM.gst_recoverable * SETTLE_ITEM.local_exchange_rate,0)) AS  PAYMENT_AMOUNT_USD					
	FROM 
	AW_SRC.ebao_na.claim_T_CLM_SETTLE AS SETTLE
	LEFT JOIN AW_SRC.ebao_na.claim_T_CLM_SETTLE_PAYEE AS SETTLE_PAYEE
	ON SETTLE_PAYEE.SETTLE_ID = SETTLE.SETTLE_ID
	AND SETTLE_PAYEE.region_source = SETTLE.region_source
	LEFT JOIN AW_SRC.ebao_na.claim_T_CLM_SETTLE_ITEM AS SETTLE_ITEM
	ON SETTLE_ITEM.SETTLE_PAYEE_ID = SETTLE_PAYEE.SETTLE_PAYEE_ID	
	AND SETTLE_ITEM.region_source = SETTLE_PAYEE.region_source
	WHERE  
	SETTLE.SETTLEMENT_NO IS NOT NULL
	AND SETTLE_ITEM.payment_type  IS NOT NULL
	GROUP BY 	SETTLE.region_source,SETTLE.CASE_ID ,SETTLE_ITEM.ITEM_ID
),
reserves AS
(
 
		SELECT
			RESERVE.region_source,
			RESERVE.ITEM_ID,
			SUM(RESERVE_HISTORY.OUTSTANDING_CHANGED) AS MVMT_AMT
		FROM
		AW_SRC.ebao_na.claim_T_CLM_RESERVE AS RESERVE
		LEFT JOIN AW_SRC.ebao_na.claim_T_CLM_RESERVE_TYPE AS RESERVE_TYPE
		ON RESERVE_TYPE.RESERVE_TYPE_CODE = RESERVE.RESERVE_TYPE
		AND RESERVE_TYPE.region_source = RESERVE.region_source
		LEFT JOIN AW_SRC.ebao_na.claim_T_CLM_RESERVE_HIS AS RESERVE_HISTORY
		ON RESERVE_HISTORY.ITEM_ID = RESERVE.ITEM_ID
		AND RESERVE_HISTORY.RESERVE_TYPE = RESERVE.RESERVE_TYPE
		AND RESERVE_HISTORY.region_source = RESERVE.region_source
		WHERE  RESERVE_HISTORY.outstanding_changed <> 0.00
		--AND RESERVE.lock_flag = 'N'
		GROUP BY RESERVE.region_source,RESERVE.ITEM_ID
 
),
source_audit AS
(
SELECT  convert(varchar, getdate(), 101) as AuditDate,
			ROUND(SUM(ISNULL(payments.PAYMENT_AMOUNT,0)),2) AS Gross_paid_orig_src,
			ROUND(SUM(ISNULL(payments.PAYMENT_AMOUNT_USD,0)),2) AS Gross_paid_USD_src,
			ROUND(SUM(ISNULL(reserves.MVMT_AMT,0)),2) as Gross_Reserve_orig_src
FROM AW_SRC.ebao_na.claim_T_CLM_CASE CLAIM
LEFT JOIN AW_SRC.ebao_na.claim_T_CLM_OBJECT SUBCLAIM
ON SUBCLAIM.CASE_ID = CLAIM.CASE_ID   
AND SUBCLAIM.region_source = CLAIM.region_source
LEFT JOIN AW_SRC.ebao_na.claim_T_CLM_ITEM ITEM	
ON  SUBCLAIM.OBJECT_ID = ITEM.OBJECT_ID 
AND SUBCLAIM.region_source = ITEM.region_source 
LEFT JOIN AW_SRC.eBao_na.claim_t_clm_policy AS POLICY
	ON POLICY.case_id = CLAIM.case_id
	AND policy.region_source = CLAIM.region_source
LEFT JOIN payments ON payments.case_id = CLAIM.case_id AND payments.item_id = ITEM.item_id AND payments.region_source = ITEM.region_source
LEFT JOIN reserves ON reserves.ITEM_ID = ITEM.ITEM_ID AND reserves.region_source = ITEM.region_source
WHERE CAST(claim.product_code AS VARCHAR(20))<> '2020401' --EXCLUDE PRODUCT_TYPE_CODE <> 'GNRC'	  AND PRODUCT.PRODUCT_DESC <> 'GENERIC PRODUCT'
AND UPPER(SUBCLAIM.STATUS_CODE) NOT IN ('FNOL', 'REJECTED','REJECT')
AND SUBCLAIM.STATUS_CODE IS NOT NULL
AND POLICY.aw_policy_id IS NOT NULL
),
staging_audit AS 
(--staging
SELECT convert(varchar, getdate(), 101) as AuditDate, 
	SUM(CAST(TRANS_AMT AS MONEY)) as Gross_paid_orig_staging, SUM(CAST(TRANS_AMT_USD AS MONEY)) as Gross_paid_USD_staging,
	SUM(CAST(MVMT_AMT AS MONEY)) as Gross_Reserve_orig_staging,SUM(CAST(MVMT_AMT_USD AS MONEY) )  as Gross_Reserve_USD_staging
FROM EDW_Staging.eBao_na.TdsClaims
),
rsdc_audit AS
(
--RSDC
SELECT
	convert(varchar, getdate(), 101) as AuditDate,
	SUM(RSC.CLM_PD_ORIG     ) AS GrossPaidClaimOrig, 
	SUM(CLM_PD_USD     ) AS GrossPaidClaimUSD, 
	SUM(CLM_PD_RI_USD  ) AS CededPaidClaim, 
		SUM(RSC.CLM_RES_ORIG   ) AS GrossReserve_orig, 
	SUM(CLM_RES_USD   ) AS GrossReserveUSD, 
	SUM(CLM_RES_RI_USD ) AS CededReserve
FROM
	EDW_PREPROD.whsusr.RS_DIRECT_CLAIM	AS RSC
	INNER JOIN EDW_PREPROD.dbo.ATT_DAY_	AS trn	ON trn.BE_ID = RSC.ENTRY_DATE_DAY__OID
	INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT	AS POL		ON RSC.DIRECT_MSTR_PLCY_OID=POL.BE_ID
	INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI		AS RIPOL	ON RSC.CEDED_MSTR_PLCY_OID=RIPOL.BE_ID
	INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW			AS CLM		ON RSC.CLM_SECT_OID=CLM.BE_ID
WHERE
	rsc.source_key = 19
	AND ISNULL(rsc.is_procede,0) = 0
)
select coalesce(sc.AuditDate, stg.AuditDate, rsdc.AuditDate) as AuditDate,
	isnull(sc.Gross_paid_orig_src, 0) as Gross_paid_orig_src, isnull(sc.Gross_paid_USD_src, 0) as Gross_paid_USD_src, isnull(sc.Gross_Reserve_orig_src, 0) as Gross_Reserve_orig_src,
	isnull(stg.Gross_paid_orig_staging, 0) as Gross_paid_orig_staging, isnull(stg.Gross_paid_USD_staging, 0) as Gross_paid_USD_staging, 
	isnull(stg.Gross_Reserve_orig_staging, 0) as Gross_Reserve_orig_staging, isnull(stg.Gross_Reserve_USD_staging, 0) as Gross_Reserve_USD_staging,
	isnull(rsdc.GrossPaidClaimOrig, 0) as GrossPaidClaimOrig, isnull(rsdc.GrossPaidClaimUSD, 0) as GrossPaidClaimUSD, 
	isnull(rsdc.GrossReserve_orig, 0) as GrossReserve_orig, isnull(rsdc.GrossReserveUSD, 0) as GrossReserveUSD
into #report
from source_audit as sc
full join staging_audit as stg on sc.AuditDate = stg.AuditDate
full join rsdc_audit as rsdc on sc.AuditDate = rsdc.AuditDate

drop table if exists #pivotedreport;

create table #pivotedreport (auditdate date, metric varchar(100), amount_src money, amount_staging money, amount_rsdc money)

insert #pivotedreport (auditdate, metric, amount_src, amount_staging, amount_rsdc)
select AuditDate, 'Gross Paid Orig', Gross_paid_orig_src, Gross_paid_orig_staging, GrossPaidClaimOrig
from #report
union all
select AuditDate, 'Gross Paid USD', Gross_paid_USD_src, Gross_paid_USD_staging, GrossPaidClaimUSD
from #report
union all
select AuditDate, 'Gross Reserve Orig', Gross_Reserve_orig_src, Gross_Reserve_orig_staging, GrossReserve_orig
from #report
union all
select AuditDate, 'Gross Reserve USD', Gross_Reserve_orig_src, Gross_Reserve_USD_staging, GrossReserveUSD
from #report

DECLARE @tableHTML NVARCHAR(MAX);

SET @tableHTML = N'<H1>eBao NA Audit Report</H1>' + N'<table border="1">'
    + N'<tr><th>Audit Date</th><th>Metric</th>'
    + N'<th>SRC</th><th>Staging</th><th>RSDC</th></tr>'
    + CAST((
            SELECT td = auditdate, '',
                td = metric, '',
                td = FORMAT(amount_src, 'C', 'en-us'), '',
                td = FORMAT(amount_staging, 'C', 'en-us'), '',
                td = FORMAT(amount_rsdc, 'C', 'en-us')
            FROM #pivotedreport
			ORDER BY auditdate, metric
            FOR XML PATH('tr'),
                TYPE
            ) AS NVARCHAR(MAX))
    + N'</table>';

DECLARE @subject VARCHAR(200) = 'eBao NA Audit Report '  + @@servername 
 
EXEC msdb.dbo.sp_send_dbmail  
     @profile_name = 'AWACGBL_EDW',  
     @recipients = 'sonal.pathak@awac.com;pravin.bhosala@awacexternal.com',    
	 @body = @tableHTML,
     @body_format = 'HTML',
	 @subject = @subject ;
