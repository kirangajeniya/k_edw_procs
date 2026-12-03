-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_additional_policy_fields_SG


CREATE PROCEDURE dbo.usp_load_additional_policy_fields_SG
AS
    SET NOCOUNT ON;
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;


    BEGIN TRY 

        BEGIN TRANSACTION; 

        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'PREMIUM SINGAPORE';
        
        DELETE  EDW_Staging.dbo.additional_policy_fields
        WHERE   source_key = @source_key; 

		/*--Delta load - Number of days to stage--*/
        DECLARE @days_tostage INT;
        SELECT  @days_tostage = control_value_int
        FROM    EDW_PREPROD.edw2.build_control
        WHERE   control_name = 'premium_days_to_stage';

		/*Create claim's policy list to consider post AW acquisition*/
		IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('TEMPDB.DBO.#CLMENTRY'))
            DROP TABLE #CLMENTRY;

            SELECT  DISTINCT
                    c.claim ,
                    c.policy ,
                    c.rencnt
            INTO    #CLMENTRY
            FROM    AW_SRC.premium_singapore.clm100 c
                    LEFT JOIN AW_SRC.premium_singapore.clm130 gp ON c.claim = gp.claim
                    LEFT JOIN AW_SRC.premium_singapore.clm131 gr ON c.claim = gr.claim
                    LEFT JOIN AW_SRC.premium_singapore.clm301 cp ON c.claim = cp.claim
            WHERE    
                    (
                    CAST(c.entdat AS DATE) >= '2015-04-01'
                    OR CAST(IsNull(gp.trndat,gp.entdat) AS DATE) >= '2015-04-01'
                    OR CAST(IsNull(gr.trndat,gr.entdat) AS DATE) >= '2015-04-01'
                    OR CAST(IsNull(cp.trndat,cp.entdat) AS DATE) >= '2015-04-01'
                    )
                    
        /*Create dataset for post acquisition policies*/
        IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('TEMPDB.DBO.#postacquisition_policy') )
        DROP TABLE #postacquisition_policy;

        SELECT  DISTINCT
                policy AS policy ,
                rencnt AS rencnt
        INTO    #postacquisition_policy
        FROM    AW_SRC.premium_singapore.uwm100 p
        WHERE   ( dbo.IsNullOrBlank(p.comdat, p.trndat) >= '2015-04-01'
                      OR p.trndat >= '2015-04-01'
                      OR p.expdat >= '2015-04-01'
                      OR EXISTS ( SELECT    1
                                  FROM      #CLMENTRY c
                                  WHERE     c.policy = p.policy
                                            AND c.rencnt = p.rencnt )
                );

		CREATE INDEX temp ON #postacquisition_policy(policy,rencnt) ;

				/*--Create dataset to list the facultative and treaty policies in uwm200 --*/
        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#ri_policies') )
            DROP  TABLE #ri_policies;
                    
        SELECT  DISTINCT
                a.policy ,
                a.rencnt ,
                a.PolicyCodeType ,
                rico = CASE WHEN PolicyCodeType = 'FNP' THEN NULL
                            ELSE a.rico
                       END
        INTO    #ri_policies
        FROM    ( SELECT    ri.policy ,
                            ri.rencnt ,
                            CASE WHEN csftq IN ( 'C', 'D', 'F', '' )
                                 THEN 'FNP'
                                 ELSE 'TTY'
                            END AS PolicyCodeType ,
							ri.rico ,
                            RANK() OVER ( PARTITION BY ri.policy, ri.rencnt ORDER BY ri.endcnt DESC ) AS is_current
                  FROM      AW_SRC.premium_singapore.uwm200 ri
                            INNER JOIN AW_SRC.premium_singapore.uwm100 p ON p.policy = ri.policy
                                                              AND p.rencnt = ri.rencnt
                                                              AND p.endcnt = ri.endcnt
                  WHERE     p.branch = 'SB'
							AND ISNULL(ri.deleted_flag, 0) != 1
							AND ISNULL(p.deleted_flag, 0) != 1
							
                ) AS a
        WHERE   a.is_current = 1
				AND rico IS NOT NULL;


        INSERT  INTO EDW_Staging.dbo.additional_policy_fields
                ( POLICYCODE ,
                  SPECIALTYFLAG ,
                  RELEASEDFLAG ,
                  CAMPAIGNCODE ,
                  GIASUBCLASS ,
                  OCCUPATION ,
                  TRAVELREGION ,
                  BUSINESSTYPE ,
                  SMELRISKRFLOWPLD ,
                  COMMERCIALPERSONAL ,
                  GIRO ,
                  WINBACK ,
                  TYPEOFCARGOCAT ,
                  TYPEOFSHIPMENT ,
                  EXTENSIONRISKS ,
                  CARGOUWCATEGORIES ,
                  PAYMENTFRAMEWORK ,
                  CITIBANKEXCEPTIONS ,
                  PARALLELIMPORTCAR ,
                  ONESTOPCARGOFREIGHT ,
                  CARGONEWRENEWAL ,
                  RIARRANGEMENT ,
                  CUSTOMERSUPPLIEREX ,
                  CATEGORY ,
                  REVIEWREFER ,
                  HULLBUSINESSCLASS ,
                  CANCELLATIONREASON ,
                  TYPEOFCARGO ,
                  NEARATING ,
                  PORTFOLIOTRANSFER ,
                  RENEWABLESOTHER ,
                  ASSUREDSLOCATION ,
                  LEADERFOLLOWER ,
                  PACKAGETYPE ,
                  QuotationNumber ,
                  BillingAccountNumber ,
                  FinancialInterestReference ,
                  CedingCompanyCessionNumber ,
                  CedingCompanySumInsured ,
                  source_key
                )
                SELECT  REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        SPECIALTYFLAG ,
                        RELEASEDFLAG ,
                        CAMPAIGNCODE ,
                        GIASUBCLASS ,
                        OCCUPATION ,
                        TRAVELREGION ,
                        BUSINESSTYPE ,
                        SMELRISKRFLOWPLD ,
                        COMMERCIALPERSONAL ,
                        GIRO ,
                        WINBACK ,
                        TYPEOFCARGOCAT ,
                        TYPEOFSHIPMENT ,
                        EXTENSIONRISKS ,
                        CARGOUWCATEGORIES ,
                        PAYMENTFRAMEWORK ,
                        CITIBANKEXCEPTIONS ,
                        PARALLELIMPORTCAR ,
                        ONESTOPCARGOFREIGHT ,
                        CARGONEWRENEWAL ,
                        RIARRANGEMENT ,
                        CUSTOMERSUPPLIEREX ,
                        CATEGORY ,
                        REVIEWREFER ,
                        HULLBUSINESSCLASS ,
                        CANCELLATIONREASON ,
                        TYPEOFCARGO ,
                        NEARATING ,
                        PORTFOLIOTRANSFER ,
                        RENEWABLESOTHER ,
                        ASSUREDSLOCATION ,
                        LEADERFOLLOWER ,
                        PACKAGETYPE ,
                        QUOTATIONNUMBER ,
                        BILLINGACCOUNTNUMBER ,
                        FINANCIALINTERESTREFERENCE ,
                        CEDINGCOMPANYCESSIONNUMBER ,
                        CEDINGCOMPANYSUMINSURED ,
                        @source_key
                FROM    ( SELECT    p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    CASE WHEN p.spcbus = 'S' THEN 'Y'
                                         WHEN p.spcbus = 'N' THEN 'N'
                                    END AS SPECIALTYFLAG ,
                                    CASE WHEN p.releas = 1 THEN 'Y'
                                         WHEN p.releas = 0 THEN 'N'
                                    END AS RELEASEDFLAG ,
                                    CASE WHEN VW.StatTypeCode = 002
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 002
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 002
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 002
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 002
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 002
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 002
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 002
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 002
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 002
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 002
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 002
                                         THEN VW11.StatValueShortDesc
                                    END AS CAMPAIGNCODE ,
                                    CASE WHEN VW.StatTypeCode = 006
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 006
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 006
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 006
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 006
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 006
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 006
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 006
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 006
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 006
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 006
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 006
                                         THEN VW11.StatValueShortDesc
                                    END AS GIASUBCLASS ,
                                    CASE WHEN VW.StatTypeCode = 011
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 011
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 011
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 011
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 011
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 011
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 011
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 011
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 011
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 011
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 011
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 011
                                         THEN VW11.StatValueShortDesc
                                    END AS OCCUPATION ,
                                    CASE WHEN VW.StatTypeCode = 026
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 026
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 026
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 026
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 026
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 026
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 026
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 026
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 026
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 026
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 026
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 026
                                         THEN VW11.StatValueShortDesc
                                    END AS TRAVELREGION ,
                                    CASE WHEN VW.StatTypeCode = 31
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 31
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 31
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 31
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 31
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 31
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 31
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 31
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 31
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 31
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 31
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 31
                                         THEN VW11.StatValueShortDesc
                                    END AS BUSINESSTYPE ,
                                    CASE WHEN VW.StatTypeCode = 043
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 043
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 043
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 043
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 043
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 043
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 043
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 043
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 043
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 043
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 043
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 043
                                         THEN VW11.StatValueShortDesc
                                    END AS SMELRISKRFLOWPLD ,
                                    CASE WHEN VW.StatTypeCode = 044
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 044
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 044
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 044
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 044
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 044
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 044
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 044
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 044
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 044
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 044
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 044
                                         THEN VW11.StatValueShortDesc
                                    END AS COMMERCIALPERSONAL ,
                                    CASE WHEN VW.StatTypeCode = 045
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 045
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 045
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 045
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 045
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 045
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 045
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 045
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 045
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 045
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 045
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 045
                                         THEN VW11.StatValueShortDesc
                                    END AS GIRO ,
                                    CASE WHEN VW.StatTypeCode = 046
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 046
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 046
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 046
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 046
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 046
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 046
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 046
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 046
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 046
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 046
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 046
                                         THEN VW11.StatValueShortDesc
                                    END AS WINBACK ,
                                    CASE WHEN VW.StatTypeCode = 047
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 047
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 047
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 047
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 047
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 047
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 047
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 047
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 047
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 047
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 047
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 047
                                         THEN VW11.StatValueShortDesc
                                    END AS TYPEOFCARGOCAT ,
                                    CASE WHEN VW.StatTypeCode = 048
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 048
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 048
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 048
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 048
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 048
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 048
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 048
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 048
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 048
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 048
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 048
                                         THEN VW11.StatValueShortDesc
                                    END AS TYPEOFSHIPMENT ,
                                    CASE WHEN VW.StatTypeCode = 049
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 049
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 049
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 049
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 049
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 049
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 049
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 049
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 049
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 049
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 049
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 049
                                         THEN VW11.StatValueShortDesc
                                    END AS EXTENSIONRISKS ,
                                    CASE WHEN VW.StatTypeCode = 050
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 050
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 050
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 050
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 050
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 050
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 050
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 050
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 050
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 050
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 050
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 050
                                         THEN VW11.StatValueShortDesc
                                    END AS CARGOUWCATEGORIES ,
                                    CASE WHEN VW.StatTypeCode = 054
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 054
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 054
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 054
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 054
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 054
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 054
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 054
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 054
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 054
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 054
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 054
                                         THEN VW11.StatValueShortDesc
                                    END AS PAYMENTFRAMEWORK ,
                                    CASE WHEN VW.StatTypeCode = 055
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 055
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 055
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 055
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 055
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 055
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 055
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 055
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 055
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 055
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 055
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 055
                                         THEN VW11.StatValueShortDesc
                                    END AS CITIBANKEXCEPTIONS ,
                                    CASE WHEN VW.StatTypeCode = 056
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 056
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 056
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 056
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 056
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 056
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 056
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 056
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 056
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 056
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 056
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 056
                                         THEN VW11.StatValueShortDesc
                                    END AS PARALLELIMPORTCAR ,
                                    CASE WHEN VW.StatTypeCode = 057
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 057
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 057
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 057
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 057
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 057
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 057
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 057
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 057
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 057
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 057
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 057
                                         THEN VW11.StatValueShortDesc
                                    END AS ONESTOPCARGOFREIGHT ,
                                    CASE WHEN VW.StatTypeCode = 058
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 058
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 058
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 058
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 058
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 058
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 058
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 058
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 058
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 058
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 058
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 058
                                         THEN VW11.StatValueShortDesc
                                    END AS CARGONEWRENEWAL ,
                                    CASE WHEN VW.StatTypeCode = 059
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 059
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 059
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 059
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 059
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 059
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 059
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 059
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 059
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 059
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 059
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 059
                                         THEN VW11.StatValueShortDesc
                                    END AS RIARRANGEMENT ,
                                    CASE WHEN VW.StatTypeCode = 060
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 060
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 060
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 060
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 060
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 060
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 060
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 060
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 060
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 060
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 060
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 060
                                         THEN VW11.StatValueShortDesc
                                    END AS CUSTOMERSUPPLIEREX ,
                                    CASE WHEN VW.StatTypeCode = 061
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 061
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 061
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 061
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 061
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 061
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 061
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 061
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 061
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 061
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 061
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 061
                                         THEN VW11.StatValueShortDesc
                                    END AS CATEGORY ,
                                    CASE WHEN VW.StatTypeCode = 065
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 065
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 065
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 065
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 065
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 065
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 065
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 065
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 065
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 065
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 065
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 065
                                         THEN VW11.StatValueShortDesc
                                    END AS REVIEWREFER ,
                                    CASE WHEN VW.StatTypeCode = 066
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 066
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 066
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 066
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 066
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 066
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 066
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 066
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 066
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 066
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 066
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 066
                                         THEN VW11.StatValueShortDesc
                                    END AS HULLBUSINESSCLASS ,
                                    CASE WHEN VW.StatTypeCode = 067
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 067
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 067
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 067
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 067
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 067
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 067
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 067
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 067
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 067
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 067
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 067
                                         THEN VW11.StatValueShortDesc
                                    END AS CANCELLATIONREASON ,
                                    CASE WHEN VW.StatTypeCode = 070
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 070
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 070
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 070
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 070
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 070
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 070
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 070
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 070
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 070
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 070
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 070
                                         THEN VW11.StatValueShortDesc
                                    END AS TYPEOFCARGO ,
                                    CASE WHEN VW.StatTypeCode = 071
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 071
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 071
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 071
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 071
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 071
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 071
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 071
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 071
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 071
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 071
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 071
                                         THEN VW11.StatValueShortDesc
                                    END AS NEARATING ,
                                    CASE WHEN VW.StatTypeCode = 072
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 072
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 072
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 072
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 072
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 072
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 072
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 072
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 072
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 072
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 072
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 072
                                         THEN VW11.StatValueShortDesc
                                    END AS PORTFOLIOTRANSFER ,
                                    CASE WHEN VW.StatTypeCode = 074
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 074
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 074
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 074
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 074
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 074
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 074
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 074
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 074
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 074
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 074
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 074
                                         THEN VW11.StatValueShortDesc
                                    END AS RENEWABLESOTHER ,
                                    CASE WHEN VW.StatTypeCode = 075
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 075
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 075
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 075
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 075
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 075
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 075
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 075
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 075
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 075
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 075
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 075
                                         THEN VW11.StatValueShortDesc
                                    END AS ASSUREDSLOCATION ,
                                    CASE WHEN VW.StatTypeCode = 076
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 076
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 076
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 076
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 076
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 076
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 076
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 076
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 076
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 076
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 076
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 076
                                         THEN VW11.StatValueShortDesc
                                    END AS LEADERFOLLOWER ,
                                    CASE WHEN VW.StatTypeCode = 077
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 077
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 077
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 077
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 077
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 077
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 077
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 077
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 077
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 077
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 077
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 077
                                         THEN VW11.StatValueShortDesc
                                    END AS PACKAGETYPE ,
                                    p.quotno AS QUOTATIONNUMBER ,
                                    p.acno1 AS BILLINGACCOUNTNUMBER ,
                                    p.finint AS FINANCIALINTERESTREFERENCE ,
                                    p.cedces AS CEDINGCOMPANYCESSIONNUMBER ,
                                    p.cedsi AS CEDINGCOMPANYSUMINSURED ,
                                    RANK() OVER ( PARTITION BY p.policy,
                                                  p.rencnt ORDER BY p.endcnt DESC ) AS rnk
                          FROM      AW_SRC.premium_singapore.uwm100 p
									INNER JOIN #postacquisition_policy pa ON pa.policy = p.policy AND pa.rencnt = p.rencnt
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW ON SUBSTRING(p.styp20,
                                                              1, 3) = VW.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              1, 4) = VW.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW1 ON SUBSTRING(p.styp20,
                                                              5, 3) = VW1.StatTypeCode
                                                              AND SUBSTRING(p.styp20,
                                                              5, 4) = VW1.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW2 ON SUBSTRING(p.styp20,
                                                              9, 3) = VW2.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              9, 4) = VW2.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW3 ON SUBSTRING(p.styp20,
                                                              13, 3) = VW3.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              13, 4) = VW3.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW4 ON SUBSTRING(p.styp20,
                                                              17, 3) = VW4.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              17, 4) = VW4.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW5 ON SUBSTRING(p.styp20,
                                                              21, 3) = VW5.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              21, 4) = VW5.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW6 ON SUBSTRING(p.styp20,
                                                              25, 3) = VW6.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              25, 4) = VW6.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW7 ON SUBSTRING(p.styp20,
                                                              29, 3) = VW7.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              29, 4) = VW7.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW8 ON SUBSTRING(p.styp20,
                                                              33, 3) = VW8.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              33, 4) = VW8.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW9 ON SUBSTRING(p.styp20,
                                                              37, 3) = VW9.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              37, 4) = VW9.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW10 ON SUBSTRING(p.styp20,
                                                              41, 3) = VW10.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              41, 4) = VW10.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW11 ON SUBSTRING(p.styp20,
                                                              45, 3) = VW11.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              45, 4) = VW11.StatValueCode
                          WHERE     1 = 1
                                    AND p.branch = 'SB'
									AND ISNULL(p.deleted_flag, 0) != 1
									AND (p.releas = 1 OR (p.releas= 0 AND p.endcnt=0) )
									AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))
                        ) AS a
                WHERE   rnk = 1

                UNION ALL
				
				/*--  RI Policy Code for Treaty Policies --*/
                SELECT	DISTINCT
                        REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        SPECIALTYFLAG ,
                        RELEASEDFLAG ,
                        CAMPAIGNCODE ,
                        GIASUBCLASS ,
                        OCCUPATION ,
                        TRAVELREGION ,
                        BUSINESSTYPE ,
                        SMELRISKRFLOWPLD ,
                        COMMERCIALPERSONAL ,
                        GIRO ,
                        WINBACK ,
                        TYPEOFCARGOCAT ,
                        TYPEOFSHIPMENT ,
                        EXTENSIONRISKS ,
                        CARGOUWCATEGORIES ,
                        PAYMENTFRAMEWORK ,
                        CITIBANKEXCEPTIONS ,
                        PARALLELIMPORTCAR ,
                        ONESTOPCARGOFREIGHT ,
                        CARGONEWRENEWAL ,
                        RIARRANGEMENT ,
                        CUSTOMERSUPPLIEREX ,
                        CATEGORY ,
                        REVIEWREFER ,
                        HULLBUSINESSCLASS ,
                        CANCELLATIONREASON ,
                        TYPEOFCARGO ,
                        NEARATING ,
                        PORTFOLIOTRANSFER ,
                        RENEWABLESOTHER ,
                        ASSUREDSLOCATION ,
                        LEADERFOLLOWER ,
                        PACKAGETYPE ,
                        QUOTATIONNUMBER ,
                        BILLINGACCOUNTNUMBER ,
                        FINANCIALINTERESTREFERENCE ,
                        CEDINGCOMPANYCESSIONNUMBER ,
                        CEDINGCOMPANYSUMINSURED ,
                        @source_key
                FROM    ( SELECT    'PSG' + UPPER(CAST(c.rico AS VARCHAR(20))) AS PolicyCode ,
                                    --CASE WHEN p.spcbus = 'S' THEN 'Y'
                                    --     WHEN p.spcbus = 'N' THEN 'N'
                                    --END AS SPECIALTYFLAG ,
									'Y' AS SPECIALTYFLAG ,
                                    'Y' AS RELEASEDFLAG ,
                                    NULL AS CAMPAIGNCODE ,
                                    NULL AS GIASUBCLASS ,
                                    NULL AS OCCUPATION ,
                                    NULL AS TRAVELREGION ,
                                    NULL AS BUSINESSTYPE ,
                                    NULL AS SMELRISKRFLOWPLD ,
                                    NULL AS COMMERCIALPERSONAL ,
                                    NULL AS GIRO ,
                                    NULL AS WINBACK ,
                                    NULL AS TYPEOFCARGOCAT ,
                                    NULL AS TYPEOFSHIPMENT ,
                                    NULL AS EXTENSIONRISKS ,
                                    NULL AS CARGOUWCATEGORIES ,
                                    NULL AS PAYMENTFRAMEWORK ,
                                    NULL AS CITIBANKEXCEPTIONS ,
                                    NULL AS PARALLELIMPORTCAR ,
                                    NULL AS ONESTOPCARGOFREIGHT ,
                                    NULL AS CARGONEWRENEWAL ,
                                    NULL AS RIARRANGEMENT ,
                                    NULL AS CUSTOMERSUPPLIEREX ,
                                    NULL AS CATEGORY ,
                                    NULL AS REVIEWREFER ,
                                    NULL AS HULLBUSINESSCLASS ,
                                    NULL AS CANCELLATIONREASON ,
                                    NULL AS TYPEOFCARGO ,
                                    NULL AS NEARATING ,
                                    NULL AS PORTFOLIOTRANSFER ,
                                    NULL AS RENEWABLESOTHER ,
                                    NULL AS ASSUREDSLOCATION ,
                                    NULL AS LEADERFOLLOWER ,
                                    NULL AS PACKAGETYPE ,
                                    '' AS QUOTATIONNUMBER ,
                                    '' AS BILLINGACCOUNTNUMBER ,
                                    '' AS FINANCIALINTERESTREFERENCE ,
                                    '' AS CEDINGCOMPANYCESSIONNUMBER ,
                                    0.00 AS CEDINGCOMPANYSUMINSURED ,
                                    RANK() OVER ( PARTITION BY p.policy,
                                                  p.rencnt ORDER BY p.endcnt DESC ) AS rnk
                          FROM      #ri_policies c
									INNER JOIN #postacquisition_policy pa ON pa.policy = c.policy AND pa.rencnt = c.rencnt
                                    INNER JOIN AW_SRC.premium_singapore.uwm100 p ON ( p.policy = c.policy
                                                              AND p.rencnt = c.rencnt
                                                              )
									INNER JOIN AW_SRC.premium_singapore.xmm025 tty ON c.rico = tty.treaty
                          WHERE     1 = 1
                                    AND p.branch = 'SB'
                                    AND c.PolicyCodeType = 'TTY'
									AND ISNULL(p.deleted_flag, 0) != 1
									AND (p.releas = 1 OR (p.releas= 0 AND p.endcnt=0) )
									AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))
                        ) AS a
                WHERE   rnk = 1

                UNION ALL

				/*--  RI Policy Code for Facultative Policies --*/
                SELECT	DISTINCT
                        REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        SPECIALTYFLAG ,
                        RELEASEDFLAG ,
                        CAMPAIGNCODE ,
                        GIASUBCLASS ,
                        OCCUPATION ,
                        TRAVELREGION ,
                        BUSINESSTYPE ,
                        SMELRISKRFLOWPLD ,
                        COMMERCIALPERSONAL ,
                        GIRO ,
                        WINBACK ,
                        TYPEOFCARGOCAT ,
                        TYPEOFSHIPMENT ,
                        EXTENSIONRISKS ,
                        CARGOUWCATEGORIES ,
                        PAYMENTFRAMEWORK ,
                        CITIBANKEXCEPTIONS ,
                        PARALLELIMPORTCAR ,
                        ONESTOPCARGOFREIGHT ,
                        CARGONEWRENEWAL ,
                        RIARRANGEMENT ,
                        CUSTOMERSUPPLIEREX ,
                        CATEGORY ,
                        REVIEWREFER ,
                        HULLBUSINESSCLASS ,
                        CANCELLATIONREASON ,
                        TYPEOFCARGO ,
                        NEARATING ,
                        PORTFOLIOTRANSFER ,
                        RENEWABLESOTHER ,
                        ASSUREDSLOCATION ,
                        LEADERFOLLOWER ,
                        PACKAGETYPE ,
                        QUOTATIONNUMBER ,
                        BILLINGACCOUNTNUMBER ,
                        FINANCIALINTERESTREFERENCE ,
                        CEDINGCOMPANYCESSIONNUMBER ,
                        CEDINGCOMPANYSUMINSURED ,
                        @source_key
                FROM    ( SELECT    'RI_' + p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    CASE WHEN p.spcbus = 'S' THEN 'Y'
                                         WHEN p.spcbus = 'N' THEN 'N'
                                    END AS SPECIALTYFLAG ,
                                    CASE WHEN p.releas = 1 THEN 'Y'
                                         WHEN p.releas = 0 THEN 'N'
                                    END AS RELEASEDFLAG ,
                                    CASE WHEN VW.StatTypeCode = 002
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 002
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 002
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 002
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 002
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 002
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 002
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 002
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 002
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 002
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 002
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 002
                                         THEN VW11.StatValueShortDesc
                                    END AS CAMPAIGNCODE ,
                                    CASE WHEN VW.StatTypeCode = 006
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 006
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 006
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 006
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 006
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 006
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 006
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 006
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 006
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 006
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 006
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 006
                                         THEN VW11.StatValueShortDesc
                                    END AS GIASUBCLASS ,
                                    CASE WHEN VW.StatTypeCode = 011
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 011
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 011
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 011
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 011
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 011
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 011
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 011
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 011
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 011
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 011
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 011
                                         THEN VW11.StatValueShortDesc
                                    END AS OCCUPATION ,
                                    CASE WHEN VW.StatTypeCode = 026
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 026
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 026
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 026
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 026
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 026
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 026
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 026
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 026
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 026
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 026
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 026
                                         THEN VW11.StatValueShortDesc
                                    END AS TRAVELREGION ,
                                    CASE WHEN VW.StatTypeCode = 31
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 31
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 31
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 31
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 31
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 31
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 31
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 31
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 31
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 31
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 31
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 31
                                         THEN VW11.StatValueShortDesc
                                    END AS BUSINESSTYPE ,
                                    CASE WHEN VW.StatTypeCode = 043
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 043
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 043
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 043
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 043
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 043
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 043
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 043
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 043
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 043
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 043
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 043
                                         THEN VW11.StatValueShortDesc
                                    END AS SMELRISKRFLOWPLD ,
                                    CASE WHEN VW.StatTypeCode = 044
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 044
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 044
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 044
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 044
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 044
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 044
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 044
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 044
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 044
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 044
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 044
                                         THEN VW11.StatValueShortDesc
                                    END AS COMMERCIALPERSONAL ,
                                    CASE WHEN VW.StatTypeCode = 045
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 045
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 045
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 045
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 045
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 045
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 045
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 045
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 045
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 045
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 045
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 045
                                         THEN VW11.StatValueShortDesc
                                    END AS GIRO ,
                                    CASE WHEN VW.StatTypeCode = 046
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 046
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 046
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 046
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 046
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 046
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 046
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 046
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 046
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 046
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 046
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 046
                                         THEN VW11.StatValueShortDesc
                                    END AS WINBACK ,
                                    CASE WHEN VW.StatTypeCode = 047
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 047
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 047
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 047
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 047
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 047
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 047
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 047
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 047
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 047
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 047
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 047
                                         THEN VW11.StatValueShortDesc
                                    END AS TYPEOFCARGOCAT ,
                                    CASE WHEN VW.StatTypeCode = 048
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 048
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 048
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 048
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 048
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 048
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 048
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 048
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 048
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 048
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 048
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 048
                                         THEN VW11.StatValueShortDesc
                                    END AS TYPEOFSHIPMENT ,
                                    CASE WHEN VW.StatTypeCode = 049
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 049
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 049
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 049
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 049
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 049
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 049
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 049
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 049
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 049
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 049
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 049
                                         THEN VW11.StatValueShortDesc
                                    END AS EXTENSIONRISKS ,
                                    CASE WHEN VW.StatTypeCode = 050
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 050
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 050
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 050
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 050
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 050
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 050
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 050
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 050
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 050
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 050
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 050
                                         THEN VW11.StatValueShortDesc
                                    END AS CARGOUWCATEGORIES ,
                                    CASE WHEN VW.StatTypeCode = 054
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 054
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 054
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 054
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 054
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 054
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 054
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 054
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 054
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 054
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 054
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 054
                                         THEN VW11.StatValueShortDesc
                                    END AS PAYMENTFRAMEWORK ,
                                    CASE WHEN VW.StatTypeCode = 055
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 055
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 055
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 055
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 055
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 055
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 055
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 055
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 055
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 055
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 055
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 055
                                         THEN VW11.StatValueShortDesc
                                    END AS CITIBANKEXCEPTIONS ,
                                    CASE WHEN VW.StatTypeCode = 056
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 056
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 056
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 056
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 056
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 056
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 056
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 056
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 056
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 056
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 056
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 056
                                         THEN VW11.StatValueShortDesc
                                    END AS PARALLELIMPORTCAR ,
                                    CASE WHEN VW.StatTypeCode = 057
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 057
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 057
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 057
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 057
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 057
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 057
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 057
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 057
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 057
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 057
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 057
                                         THEN VW11.StatValueShortDesc
                                    END AS ONESTOPCARGOFREIGHT ,
                                    CASE WHEN VW.StatTypeCode = 058
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 058
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 058
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 058
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 058
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 058
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 058
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 058
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 058
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 058
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 058
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 058
                                         THEN VW11.StatValueShortDesc
                                    END AS CARGONEWRENEWAL ,
                                    CASE WHEN VW.StatTypeCode = 059
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 059
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 059
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 059
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 059
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 059
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 059
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 059
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 059
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 059
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 059
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 059
                                         THEN VW11.StatValueShortDesc
                                    END AS RIARRANGEMENT ,
                                    CASE WHEN VW.StatTypeCode = 060
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 060
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 060
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 060
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 060
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 060
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 060
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 060
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 060
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 060
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 060
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 060
                                         THEN VW11.StatValueShortDesc
                                    END AS CUSTOMERSUPPLIEREX ,
                                    CASE WHEN VW.StatTypeCode = 061
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 061
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 061
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 061
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 061
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 061
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 061
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 061
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 061
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 061
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 061
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 061
                                         THEN VW11.StatValueShortDesc
                                    END AS CATEGORY ,
                                    CASE WHEN VW.StatTypeCode = 065
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 065
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 065
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 065
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 065
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 065
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 065
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 065
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 065
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 065
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 065
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 065
                                         THEN VW11.StatValueShortDesc
                                    END AS REVIEWREFER ,
                                    CASE WHEN VW.StatTypeCode = 066
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 066
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 066
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 066
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 066
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 066
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 066
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 066
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 066
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 066
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 066
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 066
                                         THEN VW11.StatValueShortDesc
                                    END AS HULLBUSINESSCLASS ,
                                    CASE WHEN VW.StatTypeCode = 067
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 067
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 067
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 067
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 067
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 067
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 067
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 067
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 067
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 067
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 067
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 067
                                         THEN VW11.StatValueShortDesc
                                    END AS CANCELLATIONREASON ,
                                    CASE WHEN VW.StatTypeCode = 070
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 070
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 070
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 070
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 070
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 070
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 070
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 070
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 070
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 070
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 070
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 070
                                         THEN VW11.StatValueShortDesc
                                    END AS TYPEOFCARGO ,
                                    CASE WHEN VW.StatTypeCode = 071
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 071
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 071
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 071
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 071
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 071
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 071
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 071
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 071
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 071
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 071
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 071
                                         THEN VW11.StatValueShortDesc
                                    END AS NEARATING ,
                                    CASE WHEN VW.StatTypeCode = 072
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 072
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 072
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 072
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 072
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 072
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 072
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 072
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 072
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 072
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 072
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 072
                                         THEN VW11.StatValueShortDesc
                                    END AS PORTFOLIOTRANSFER ,
                                    CASE WHEN VW.StatTypeCode = 074
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 074
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 074
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 074
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 074
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 074
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 074
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 074
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 074
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 074
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 074
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 074
                                         THEN VW11.StatValueShortDesc
                                    END AS RENEWABLESOTHER ,
                                    CASE WHEN VW.StatTypeCode = 075
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 075
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 075
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 075
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 075
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 075
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 075
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 075
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 075
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 075
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 075
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 075
                                         THEN VW11.StatValueShortDesc
                                    END AS ASSUREDSLOCATION ,
                                    CASE WHEN VW.StatTypeCode = 076
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 076
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 076
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 076
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 076
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 076
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 076
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 076
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 076
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 076
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 076
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 076
                                         THEN VW11.StatValueShortDesc
                                    END AS LEADERFOLLOWER ,
                                    CASE WHEN VW.StatTypeCode = 077
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 077
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 077
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 077
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 077
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 077
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 077
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 077
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 077
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 077
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 077
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 077
                                         THEN VW11.StatValueShortDesc
                                    END AS PACKAGETYPE ,
                                    p.quotno AS QUOTATIONNUMBER ,
                                    p.acno1 AS BILLINGACCOUNTNUMBER ,
                                    p.finint AS FINANCIALINTERESTREFERENCE ,
                                    p.cedces AS CEDINGCOMPANYCESSIONNUMBER ,
                                    p.cedsi AS CEDINGCOMPANYSUMINSURED ,
                                    RANK() OVER ( PARTITION BY p.policy,
                                                  p.rencnt ORDER BY p.endcnt DESC ) AS rnk
                          FROM      #ri_policies ri
									INNER JOIN #postacquisition_policy pa ON pa.policy = ri.policy AND pa.rencnt = ri.rencnt
                                    INNER JOIN AW_SRC.premium_singapore.uwm100 p ON p.policy = ri.policy
                                                              AND p.rencnt = ri.rencnt
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW ON SUBSTRING(p.styp20,
                                                              1, 3) = VW.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              1, 4) = VW.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW1 ON SUBSTRING(p.styp20,
                                                              5, 3) = VW1.StatTypeCode
                                                              AND SUBSTRING(p.styp20,
                                                              5, 4) = VW1.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW2 ON SUBSTRING(p.styp20,
                                                              9, 3) = VW2.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              9, 4) = VW2.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW3 ON SUBSTRING(p.styp20,
                                                              13, 3) = VW3.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              13, 4) = VW3.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW4 ON SUBSTRING(p.styp20,
                                                              17, 3) = VW4.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              17, 4) = VW4.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW5 ON SUBSTRING(p.styp20,
                                                              21, 3) = VW5.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              21, 4) = VW5.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW6 ON SUBSTRING(p.styp20,
                                                              25, 3) = VW6.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              25, 4) = VW6.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW7 ON SUBSTRING(p.styp20,
                                                              29, 3) = VW7.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              29, 4) = VW7.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW8 ON SUBSTRING(p.styp20,
                                                              33, 3) = VW8.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              33, 4) = VW8.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW9 ON SUBSTRING(p.styp20,
                                                              37, 3) = VW9.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              37, 4) = VW9.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW10 ON SUBSTRING(p.styp20,
                                                              41, 3) = VW10.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              41, 4) = VW10.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW11 ON SUBSTRING(p.styp20,
                                                              45, 3) = VW11.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              45, 4) = VW11.StatValueCode
                          WHERE     1 = 1
                                    AND p.branch = 'SB'
                                    AND ri.PolicyCodeType = 'FNP'
									AND ISNULL(p.deleted_flag, 0) != 1
									AND (p.releas = 1 OR (p.releas= 0 AND p.endcnt=0) )
									AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))
                        ) a
                WHERE   a.rnk = 1;

/* UPADTING STATCODE 'AENP' */

        UPDATE  STAT
        SET     AUEXTNOTICEPERIOD = '6 MTHS AUTO/3 MTHS NOTICE'
        FROM    EDW_Staging.dbo.additional_policy_fields STAT
                JOIN AW_SRC.premium_singapore.UWM100 P ON p.policy + '_'+ CAST(p.rencnt AS VARCHAR(3)) = STAT.POLICYCODE
        WHERE   CHARINDEX('AENP', p.styp20) > 0;	
				
		/*Gather info for etl_controller*/
			
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	
