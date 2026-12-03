-- Database: SRC_LLOYDS_DB
-- Schema: rpt
-- Procedure: lloyds_audit_supplementary

CREATE PROC [rpt].[lloyds_audit_supplementary]
AS 
    BEGIN
        SET NOCOUNT ON

        SELECT  EDWSRCCompareID AS report_order ,
                ETLLoadID AS load_id ,
                EntryDate AS entry_date ,
                RowIdentifier AS source ,
                WrittenPremiumGrossOriginalReportedDirectITD AS Gross_Reported_Premium_Direct_ITD ,
                WrittenPremiumGrossOriginalReportedDirectMTD AS Gross_Reported_Premium_Direct_MTD ,
                WrittenPremiumGrossOriginalReportedAssumedITD AS Gross_Reported_Premium_Assumed_ITD ,
                WrittenPremiumGrossOriginalReportedAssumedMTD AS Gross_Reported_Premium_Assumed_MTD
        FROM    SRC_LLOYDS_DB.audit.EDWSRCCompare
        WHERE   ETLLoadID = ( SELECT    MAX(etlloadid)
                              FROM      SRC_LLOYDS_DB.audit.EDWSRCCompare
                              WHERE     EntryDate > GETDATE() - 0.25
                            )
                AND audit.EDWSRCCompare.AuditTypeID = 2
                    
    END


