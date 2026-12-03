-- Database: SRC_LLOYDS_DB
-- Schema: rpt
-- Procedure: lloyds_audit

CREATE PROC [rpt].[lloyds_audit]
AS 
    BEGIN
        SET NOCOUNT ON

        SELECT  EDWSRCCompareID AS report_order ,
                ETLLoadID AS load_id ,
                EntryDate AS entry_date ,
                rowidentifier AS source ,
                PolicyCount AS policy_count ,
                WrittenPremiumGrossOriginalEstimated AS gross_estimated_premium ,
                WrittenPremiumGrossOriginalSigned AS gross_signed_premium ,
                ClaimCount AS claim_section_count ,
                ClaimReserveDirectAssumed AS gross_reserves ,
                ClaimPaymentDirectAssumed AS gross_payments ,
                Cash AS cash
        FROM    SRC_LLOYDS_DB.audit.EDWSRCCompare
        WHERE   ETLLoadID = ( SELECT    MAX(etlloadid)
                              FROM      SRC_LLOYDS_DB.audit.EDWSRCCompare
                              WHERE     EntryDate > GETDATE() - 0.2
                            )
                AND audit.EDWSRCCompare.AuditTypeID = 1
                    
    END


