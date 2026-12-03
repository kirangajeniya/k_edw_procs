-- Database: ETL
-- Schema: support
-- Procedure: audit_edw_build

CREATE 
PROC [support].[audit_edw_build]
AS 
    BEGIN
	
        SET NOCOUNT ON 	


        DECLARE @vn_auditid AS INT, @vb_fail AS BIT = 0  
        SELECT  @vn_auditid = MAX(auditid)
        FROM    edw_staging..Audit	
	
            BEGIN
                IF EXISTS (SELECT  1 AS alert
                FROM    ( SELECT    'Genius' AS System ,
                                    'Premium' AS Measure ,
                                    EDW_Premium AS EDW_Amount ,
                                    DiffPremium AS Difference
                          FROM      edw_staging..Audit
                          WHERE     auditid = @vn_auditid
                          UNION ALL
                          SELECT    'Genius' AS System ,
                                    'Ceded Premium' AS Measure ,
                                    EDW_CededPremium AS EDW_Amount ,
                                    DiffCededPremium AS Difference
                          FROM      edw_staging..Audit
                          WHERE     auditid = @vn_auditid
                          UNION ALL
                          SELECT    'Genius' AS System ,
                                    'Brokerage' AS Measure ,
                                    EDW_Brokerage AS EDW_Amount ,
                                    DiffBrokerage AS Difference
                          FROM      edw_staging..Audit
                          WHERE     auditid = @vn_auditid
                          UNION ALL
                          SELECT    'Genius' AS System ,
                                    'Commission' AS Measure ,
                                    EDW_Commission AS EDW_Amount ,
                                    DiffCommission AS Difference
                          FROM      edw_staging..Audit
                          WHERE     auditid = @vn_auditid
                          UNION ALL
                          SELECT    'Genius' AS System ,
                                    'Ceded Commission' AS Measure ,
                                    EDW_CededCommission AS EDW_Amount ,
                                    DiffCededCommission AS Difference
                          FROM      edw_staging..Audit
                          WHERE     auditid = @vn_auditid
                          UNION ALL
                          SELECT    'Genius' AS System ,
                                    'Gross Loss ALAE Paid' AS Measure ,
                                    EDW_GrossLossALAEPaid AS EDW_Amount ,
                                    DiffGrossLossALAEPaid AS Difference
                          FROM      edw_staging..Audit
                          WHERE     auditid = @vn_auditid
                          UNION ALL
                          SELECT    'Genius' AS System ,
                                    'Ceded Loss ALAE Paid' AS Measure ,
                                    EDW_CededLossALAEPaid AS EDW_Amount ,
                                    DiffCededLossALAEPaid AS Difference
                          FROM      edw_staging..Audit
                          WHERE     auditid = @vn_auditid
                          UNION ALL
                          SELECT    'Genius' AS System ,
                                    'Gross Loss ALAE Reserves' AS Measure ,
                                    EDW_GrossLossALAEReserves AS EDW_Amount ,
                                    DiffGrossLossALAEReserves AS Difference
                          FROM      edw_staging..Audit
                          WHERE     auditid = @vn_auditid
                          UNION ALL
                          SELECT    'Genius' AS System ,
                                    'Ceded Loss ALAE Reserves' AS Measure ,
                                    EDW_CededLossALAEReserves AS EDW_Amount ,
                                    DiffCededLossALAEReserves AS Difference
                          FROM      edw_staging..Audit
                          WHERE     auditid = @vn_auditid
                          UNION ALL
                          SELECT    'Darwin' AS System ,
                                    'Premium' AS Measure ,
                                    EDW_DarwinPremium AS EDW_Amount ,
                                    DiffDarwinPremium AS Difference
                          FROM      edw_staging..Audit
                          WHERE     auditid = @vn_auditid
                          UNION ALL
                          SELECT    'Darwin' AS System ,
                                    'Ceded Premium' AS Measure ,
                                    DRW_CededPremium AS EDW_Amount ,
                                    DRW_DiffCededPremium AS DIFFERENCE
                          FROM      edw_staging..Audit
                          WHERE     auditid = @vn_auditid
                          UNION ALL
                          SELECT    'Darwin' AS System ,
                                    'Gross Loss ALAE Paid' AS Measure ,
                                    EDW_DRW_GrossLossALAEPaid AS EDW_Amount ,
                                    DRW_DiffCededLossALAEPaid AS Difference
                          FROM      edw_staging..Audit
                          WHERE     auditid = @vn_auditid
                          UNION ALL
                          SELECT    'Darwin' AS System ,
                                    'Ceded Loss ALAE Paid' AS Measure ,
                                    EDW_DRW_CededLossALAEPaid AS EDW_Amount ,
                                    DRW_DiffCededLossALAEPaid AS Difference
                          FROM      edw_staging..Audit
                          WHERE     auditid = @vn_auditid
                          UNION ALL
                          SELECT    'Darwin' AS System ,
                                    'Gross Loss ALAE Paid' AS Measure ,
                                    EDW_DRW_GrossLossALAEPaid AS EDW_Amount ,
                                    DRW_DiffGrossLossALAEPaid AS Difference
                          FROM      edw_staging..Audit
                          WHERE     auditid = @vn_auditid
                          UNION ALL
                          SELECT    'Darwin' AS System ,
                                    'Gross Loss ALAE Paid' AS Measure ,
                                    DRW_CededLossALAEReserves AS EDW_Amount ,
                                    DRW_DiffCededLossALAEReserves AS DIFFERENCE
                          FROM      edw_staging..Audit
                          WHERE     auditid = @vn_auditid
                        ) AS a
                WHERE   difference > 0.00 )
				BEGIN

				SET @vb_fail = 1
					
				END

				IF (@vb_fail = 1)
				BEGIN
				--UPDATE etl.support.etl_alerter SET custom_subject = '' WHERE job_name = ''
            
            SELECT  'Genius' AS System ,
                        'Premium' AS Measure ,
                        EDW_Premium AS EDW_Amount ,
                        DiffPremium AS Difference
                FROM    edw_staging..Audit
                WHERE   auditid = @vn_auditid
                UNION ALL
                SELECT  'Genius' AS System ,
                        'Ceded Premium' AS Measure ,
                        EDW_CededPremium AS EDW_Amount ,
                        DiffCededPremium AS Difference
                FROM    edw_staging..Audit
                WHERE   auditid = @vn_auditid
                UNION ALL
                SELECT  'Genius' AS System ,
                        'Brokerage' AS Measure ,
                        EDW_Brokerage AS EDW_Amount ,
                        DiffBrokerage AS Difference
                FROM    edw_staging..Audit
                WHERE   auditid = @vn_auditid
                UNION ALL
                SELECT  'Genius' AS System ,
                        'Commission' AS Measure ,
                        EDW_Commission AS EDW_Amount ,
                        DiffCommission AS Difference
                FROM    edw_staging..Audit
                WHERE   auditid = @vn_auditid
                UNION ALL
                SELECT  'Genius' AS System ,
                        'Ceded Commission' AS Measure ,
                        EDW_CededCommission AS EDW_Amount ,
                        DiffCededCommission AS Difference
                FROM    edw_staging..Audit
                WHERE   auditid = @vn_auditid
                UNION ALL
                SELECT  'Genius' AS System ,
                        'Gross Loss ALAE Paid' AS Measure ,
                        EDW_GrossLossALAEPaid AS EDW_Amount ,
                        DiffGrossLossALAEPaid AS Difference
                FROM    edw_staging..Audit
                WHERE   auditid = @vn_auditid
                UNION ALL
                SELECT  'Genius' AS System ,
                        'Ceded Loss ALAE Paid' AS Measure ,
                        EDW_CededLossALAEPaid AS EDW_Amount ,
                        DiffCededLossALAEPaid AS Difference
                FROM    edw_staging..Audit
                WHERE   auditid = @vn_auditid
                UNION ALL
                SELECT  'Genius' AS System ,
                        'Gross Loss ALAE Reserves' AS Measure ,
                        EDW_GrossLossALAEReserves AS EDW_Amount ,
                        DiffGrossLossALAEReserves AS Difference
                FROM    edw_staging..Audit
                WHERE   auditid = @vn_auditid
                UNION ALL
                SELECT  'Genius' AS System ,
                        'Ceded Loss ALAE Reserves' AS Measure ,
                        EDW_CededLossALAEReserves AS EDW_Amount ,
                        DiffCededLossALAEReserves AS Difference
                FROM    edw_staging..Audit
                WHERE   auditid = @vn_auditid
                UNION ALL
                SELECT  'Darwin' AS System ,
                        'Premium' AS Measure ,
                        EDW_DarwinPremium AS EDW_Amount ,
                        DiffDarwinPremium AS Difference
                FROM    edw_staging..Audit
                WHERE   auditid = @vn_auditid
                UNION ALL
                SELECT  'Darwin' AS System ,
                        'Ceded Premium' AS Measure ,
                        DRW_CededPremium AS EDW_Amount ,
                        DRW_DiffCededPremium AS DIFFERENCE
                FROM    edw_staging..Audit
                WHERE   auditid = @vn_auditid
                UNION ALL
                SELECT  'Darwin' AS System ,
                        'Gross Loss ALAE Paid' AS Measure ,
                        EDW_DRW_GrossLossALAEPaid AS EDW_Amount ,
                        DRW_DiffCededLossALAEPaid AS Difference
                FROM    edw_staging..Audit
                WHERE   auditid = @vn_auditid
                UNION ALL
                SELECT  'Darwin' AS System ,
                        'Ceded Loss ALAE Paid' AS Measure ,
                        EDW_DRW_CededLossALAEPaid AS EDW_Amount ,
                        DRW_DiffCededLossALAEPaid AS Difference
                FROM    edw_staging..Audit
                WHERE   auditid = @vn_auditid
                UNION ALL
                SELECT  'Darwin' AS System ,
                        'Gross Loss ALAE Paid' AS Measure ,
                        EDW_DRW_GrossLossALAEPaid AS EDW_Amount ,
                        DRW_DiffGrossLossALAEPaid AS Difference
                FROM    edw_staging..Audit
                WHERE   auditid = @vn_auditid
                UNION ALL
                SELECT  'Darwin' AS System ,
                        'Gross Loss ALAE Paid' AS Measure ,
                        DRW_CededLossALAEReserves AS EDW_Amount ,
                        DRW_DiffCededLossALAEReserves AS DIFFERENCE
                FROM    edw_staging..Audit
                WHERE   auditid = @vn_auditid
    				END 
			
				ELSE 
				BEGIN
				UPDATE etl.support.etl_alerter SET custom_subject = '' WHERE job_name = 'sdasdfsa'
	    
	    				END


    END
	
	END 