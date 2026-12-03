-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_additional_policy_fields_HK


CREATE PROCEDURE dbo.usp_load_additional_policy_fields_HK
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
        WHERE   source_name = 'PREMIUM HONG KONG';
        
        DELETE  EDW_Staging.dbo.additional_policy_fields
        WHERE   source_key = @source_key; 

        /*----Create dataset to list the facultative and treaty policies in uwm200 ----*/
        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#ri_policies') )
            DROP  TABLE #ri_policies;
                    
        SELECT  DISTINCT
                a.policy ,
                a.rencnt ,
                a.PolicyCodeType
        INTO    #ri_policies
        FROM    ( SELECT    ri.policy ,
                            ri.rencnt ,
                            CASE WHEN csftq IN ( 'C', 'D', 'F', '' )
                                 THEN 'FNP'
                                 ELSE 'TTY'
                            END AS PolicyCodeType ,
                            RANK() OVER ( PARTITION BY ri.policy, ri.rencnt ORDER BY ri.endcnt DESC ) AS is_current
                  FROM      AW_SRC.premium_hongkong.uwm200 ri
                            INNER JOIN AW_SRC.premium_hongkong.uwm100 p ON p.policy = ri.policy
                                                              AND p.rencnt = ri.rencnt
                                                              AND p.endcnt = ri.endcnt
                  WHERE     p.branch IN ( 'BR', 'SU' )
                ) AS a
        WHERE   a.is_current = 1;

        INSERT  INTO EDW_Staging.dbo.additional_policy_fields
                ( POLICYCODE ,
                  RELEASEDFLAG ,
                  ESTATECODE ,
                  AGEOFBLDG ,
                  ANNRENTALAMT ,
                  TYPEOFCOMMODITY ,
                  PACKING ,
                  METHODOFTRANSIT ,
                  PORTOFLOADING ,
                  PORTOFDISCHARGE ,
                  INTERESTCATEGORY ,
                  DECLARATION ,
                  LOCALGMTTIMES ,
                  NATUREOFHULL ,
                  WARFLAG ,
                  WORKS ,
                  NOOFTYPHOONSEASON ,
                  INDUSTRIALGROUPINGS ,
                  INCLBOILEREXPL ,
                  FOLLOWEDBY ,
                  COMPUTEREQUIPMENT ,
                  MAINTANEOUSPERIOD ,
                  ESTIMATEDANNUALPRM ,
                  PAYMENTGATEWAY ,
                  EPOLICY ,
                  ADDITIONALPERILS ,
                  BUSINESSSECTORS ,
                  EVENTTYPE ,
                  MANUTRAVELGROUPDIS ,
                  NCDTYPE ,
                  ONEWAYTRAVEL ,
                  POWERNONPOWER ,
                  RENEWALNEWBUSINESS ,
                  REASONOFCANCEL ,
                  REASONFORTHISTX ,
                  REVIEWANDREFER ,
                  RENEWABLESBIZ ,
                  PROFESSIONS ,
                  TENANTSOCCUPATION ,
                  TYPEOFONLINEPOL ,
                  OCCUPATIONCODE ,
                  MOTOROCCUPATIONCOD ,
                  AHOCCUPATIONCODE ,
                  VEHICLESTATUS ,
                  ECCLASSIFICATION ,
                  QuotationNumber ,
                  BillingAccountNumber ,
                  FinancialInterestReference ,
                  CedingCompanyCessionNumber ,
                  CedingCompanySumInsured ,
                  source_key
                )
                SELECT  PolicyCode ,
                        RELEASEDFLAG ,
                        ESTATECODE ,
                        AGEOFBLDG ,
                        ANNRENTALAMT ,
                        TYPEOFCOMMODITY ,
                        PACKING ,
                        METHODOFTRANSIT ,
                        PORTOFLOADING ,
                        PORTOFDISCHARGE ,
                        INTERESTCATEGORY ,
                        DECLARATION ,
                        LOCALGMTTIMES ,
                        NATUREOFHULL ,
                        WARFLAG ,
                        WORKS ,
                        NOOFTYPHOONSEASON ,
                        INDUSTRIALGROUPINGS ,
                        INCLBOILEREXPL ,
                        FOLLOWEDBY ,
                        COMPUTEREQUIPMENT ,
                        MAINTANEOUSPERIOD ,
                        ESTIMATEDANNUALPRM ,
                        PAYMENTGATEWAY ,
                        EPOLICY ,
                        ADDITIONALPERILS ,
                        BUSINESSSECTORS ,
                        EVENTTYPE ,
                        MANUTRAVELGROUPDIS ,
                        NCDTYPE ,
                        ONEWAYTRAVEL ,
                        POWERNONPOWER ,
                        RENEWALNEWBUSINESS ,
                        REASONOFCANCEL ,
                        REASONFORTHISTX ,
                        REVIEWANDREFER ,
                        RENEWABLESBIZ ,
                        PROFESSIONS ,
                        TENANTSOCCUPATION ,
                        TYPEOFONLINEPOL ,
                        OCCUPATIONCODE ,
                        MOTOROCCUPATIONCOD ,
                        AHOCCUPATIONCODE ,
                        VEHICLESTATUS ,
                        ECCLASSIFICATION ,
                        QUOTATIONNUMBER ,
                        BILLINGACCOUNTNUMBER ,
                        FINANCIALINTERESTREFERENCE ,
                        CEDINGCOMPANYCESSIONNUMBER ,
                        CEDINGCOMPANYSUMINSURED ,
                        @source_key
                FROM    ( SELECT    LTRIM(RTRIM(p.policy)) + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    CASE WHEN p.releas = 1 THEN 'Y'
                                         WHEN p.releas = 0 THEN 'N'
                                    END AS RELEASEDFLAG ,
                                    CASE WHEN VW.StatTypeCode = 'A001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'A001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'A001'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'A001'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'A001'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'A001'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'A001'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'A001'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'A001'
                                         THEN VW8.StatValueShortDesc
                                    END AS ESTATECODE ,
                                    CASE WHEN VW.StatTypeCode = 'A002'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'A002'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'A002'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'A002'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'A002'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'A002'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'A002'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'A002'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'A002'
                                         THEN VW8.StatValueShortDesc
                                    END AS AGEOFBLDG ,
                                    CASE WHEN VW.StatTypeCode = 'A003'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'A003'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'A003'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'A003'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'A003'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'A003'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'A003'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'A003'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'A003'
                                         THEN VW8.StatValueShortDesc
                                    END AS ANNRENTALAMT ,
                                    CASE WHEN VW.StatTypeCode = 'CC01'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC01'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC01'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC01'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC01'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC01'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC01'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC01'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC01'
                                         THEN VW8.StatValueShortDesc
                                    END AS TYPEOFCOMMODITY ,
                                    CASE WHEN VW.StatTypeCode = 'CC02'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC02'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC02'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC02'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC02'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC02'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC02'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC02'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC02'
                                         THEN VW8.StatValueShortDesc
                                    END AS PACKING ,
                                    CASE WHEN VW.StatTypeCode = 'CC03'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC03'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC03'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC03'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC03'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC03'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC03'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC03'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC03'
                                         THEN VW8.StatValueShortDesc
                                    END AS METHODOFTRANSIT ,
                                    CASE WHEN VW.StatTypeCode = 'CC04'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC04'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC04'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC04'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC04'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC04'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC04'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC04'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC04'
                                         THEN VW8.StatValueShortDesc
                                    END AS PORTOFLOADING ,
                                    CASE WHEN VW.StatTypeCode = 'CC05'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC05'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC05'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC05'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC05'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC05'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC05'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC05'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC05'
                                         THEN VW8.StatValueShortDesc
                                    END AS PORTOFDISCHARGE ,
                                    CASE WHEN VW.StatTypeCode = 'CC06'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC06'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC06'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC06'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC06'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC06'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC06'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC06'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC06'
                                         THEN VW8.StatValueShortDesc
                                    END AS INTERESTCATEGORY ,
                                    CASE WHEN VW.StatTypeCode = 'CC07'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC07'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC07'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC07'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC07'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC07'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC07'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC07'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC07'
                                         THEN VW8.StatValueShortDesc
                                    END AS DECLARATION ,
                                    CASE WHEN VW.StatTypeCode = 'CM01'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CM01'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CM01'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CM01'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CM01'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CM01'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CM01'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CM01'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CM01'
                                         THEN VW8.StatValueShortDesc
                                    END AS LOCALGMTTIMES ,
                                    CASE WHEN VW.StatTypeCode = 'CM02'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CM02'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CM02'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CM02'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CM02'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CM02'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CM02'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CM02'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CM02'
                                         THEN VW8.StatValueShortDesc
                                    END AS NATUREOFHULL ,
                                    CASE WHEN VW.StatTypeCode = 'CM03'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CM03'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CM03'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CM03'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CM03'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CM03'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CM03'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CM03'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CM03'
                                         THEN VW8.StatValueShortDesc
                                    END AS WARFLAG ,
                                    CASE WHEN VW.StatTypeCode = 'E001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E001'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E001'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E001'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E001'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E001'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E001'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E001'
                                         THEN VW8.StatValueShortDesc
                                    END AS WORKS ,
                                    CASE WHEN VW.StatTypeCode = 'E002'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E002'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E002'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E002'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E002'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E002'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E002'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E002'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E002'
                                         THEN VW8.StatValueShortDesc
                                    END AS NOOFTYPHOONSEASON ,
                                    CASE WHEN VW.StatTypeCode = 'E003'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E003'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E003'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E003'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E003'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E003'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E003'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E003'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E003'
                                         THEN VW8.StatValueShortDesc
                                    END AS INDUSTRIALGROUPINGS ,
                                    CASE WHEN VW.StatTypeCode = 'E004'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E004'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E004'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E004'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E004'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E004'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E004'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E004'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E004'
                                         THEN VW8.StatValueShortDesc
                                    END AS INCLBOILEREXPL ,
                                    CASE WHEN VW.StatTypeCode = 'E005'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E005'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E005'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E005'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E005'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E005'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E005'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E005'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E005'
                                         THEN VW8.StatValueShortDesc
                                    END AS FOLLOWEDBY ,
                                    CASE WHEN VW.StatTypeCode = 'E006'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E006'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E006'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E006'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E006'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E006'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E006'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E006'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E006'
                                         THEN VW8.StatValueShortDesc
                                    END AS COMPUTEREQUIPMENT ,
                                    CASE WHEN VW.StatTypeCode = 'E007'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E007'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E007'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E007'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E007'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E007'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E007'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E007'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E007'
                                         THEN VW8.StatValueShortDesc
                                    END AS MAINTANEOUSPERIOD ,
                                    CASE WHEN VW.StatTypeCode = 'EEAP'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'EEAP'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'EEAP'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'EEAP'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'EEAP'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'EEAP'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'EEAP'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'EEAP'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'EEAP'
                                         THEN VW8.StatValueShortDesc
                                    END AS ESTIMATEDANNUALPRM ,
                                    CASE WHEN VW.StatTypeCode = 'EPAY'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'EPAY'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'EPAY'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'EPAY'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'EPAY'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'EPAY'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'EPAY'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'EPAY'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'EPAY'
                                         THEN VW8.StatValueShortDesc
                                    END AS PAYMENTGATEWAY ,
                                    CASE WHEN VW.StatTypeCode = 'EPOL'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'EPOL'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'EPOL'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'EPOL'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'EPOL'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'EPOL'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'EPOL'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'EPOL'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'EPOL'
                                         THEN VW8.StatValueShortDesc
                                    END AS EPOLICY ,
                                    CASE WHEN VW.StatTypeCode = 'F001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'F001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'F001'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'F001'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'F001'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'F001'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'F001'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'F001'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'F001'
                                         THEN VW8.StatValueShortDesc
                                    END AS ADDITIONALPERILS ,
                                    CASE WHEN VW.StatTypeCode = 'F007'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'F007'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'F007'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'F007'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'F007'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'F007'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'F007'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'F007'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'F007'
                                         THEN VW8.StatValueShortDesc
                                    END AS BUSINESSSECTORS ,
                                    CASE WHEN VW.StatTypeCode = 'IEEV'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'IEEV'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'IEEV'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'IEEV'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'IEEV'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'IEEV'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'IEEV'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'IEEV'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'IEEV'
                                         THEN VW8.StatValueShortDesc
                                    END AS EVENTTYPE ,
                                    CASE WHEN VW.StatTypeCode = 'MLGD'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'MLGD'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'MLGD'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'MLGD'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'MLGD'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'MLGD'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'MLGD'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'MLGD'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'MLGD'
                                         THEN VW8.StatValueShortDesc
                                    END AS MANUTRAVELGROUPDIS ,
                                    CASE WHEN VW.StatTypeCode = 'NCDT'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'NCDT'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'NCDT'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'NCDT'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'NCDT'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'NCDT'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'NCDT'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'NCDT'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'NCDT'
                                         THEN VW8.StatValueShortDesc
                                    END AS NCDTYPE ,
                                    CASE WHEN VW.StatTypeCode = 'OWTL'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'OWTL'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'OWTL'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'OWTL'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'OWTL'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'OWTL'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'OWTL'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'OWTL'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'OWTL'
                                         THEN VW8.StatValueShortDesc
                                    END AS ONEWAYTRAVEL ,
                                    CASE WHEN VW.StatTypeCode = 'PWER'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'PWER'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'PWER'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'PWER'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'PWER'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'PWER'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'PWER'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'PWER'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'PWER'
                                         THEN VW8.StatValueShortDesc
                                    END AS POWERNONPOWER ,
                                    CASE WHEN VW.StatTypeCode = 'R/N'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'R/N'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'R/N'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'R/N'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'R/N'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'R/N'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'R/N'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'R/N'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'R/N'
                                         THEN VW8.StatValueShortDesc
                                    END AS RENEWALNEWBUSINESS ,
                                    CASE WHEN VW.StatTypeCode = 'REAS'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'REAS'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'REAS'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'REAS'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'REAS'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'REAS'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'REAS'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'REAS'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'REAS'
                                         THEN VW8.StatValueShortDesc
                                    END AS REASONOFCANCEL ,
                                    CASE WHEN VW.StatTypeCode = 'REAT'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'REAT'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'REAT'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'REAT'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'REAT'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'REAT'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'REAT'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'REAT'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'REAT'
                                         THEN VW8.StatValueShortDesc
                                    END AS REASONFORTHISTX ,
                                    CASE WHEN VW.StatTypeCode = 'RNRF'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'RNRF'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'RNRF'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'RNRF'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'RNRF'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'RNRF'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'RNRF'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'RNRF'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'RNRF'
                                         THEN VW8.StatValueShortDesc
                                    END AS REVIEWANDREFER ,
                                    CASE WHEN VW.StatTypeCode = 'RNWB'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'RNWB'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'RNWB'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'RNWB'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'RNWB'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'RNWB'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'RNWB'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'RNWB'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'RNWB'
                                         THEN VW8.StatValueShortDesc
                                    END AS RENEWABLESBIZ ,
                                    CASE WHEN VW.StatTypeCode = 'S001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'S001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'S001'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'S001'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'S001'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'S001'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'S001'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'S001'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'S001'
                                         THEN VW8.StatValueShortDesc
                                    END AS PROFESSIONS ,
                                    CASE WHEN VW.StatTypeCode = 'S002'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'S002'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'S002'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'S002'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'S002'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'S002'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'S002'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'S002'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'S002'
                                         THEN VW8.StatValueShortDesc
                                    END AS TENANTSOCCUPATION ,
                                    CASE WHEN VW.StatTypeCode = 'TOOP'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'TOOP'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'TOOP'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'TOOP'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'TOOP'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'TOOP'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'TOOP'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'TOOP'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'TOOP'
                                         THEN VW8.StatValueShortDesc
                                    END AS TYPEOFONLINEPOL ,
                                    CASE WHEN VW.StatTypeCode = 'U001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'U001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'U001'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'U001'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'U001'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'U001'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'U001'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'U001'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'U001'
                                         THEN VW8.StatValueShortDesc
                                    END AS OCCUPATIONCODE ,
                                    CASE WHEN VW.StatTypeCode = 'U002'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'U002'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'U002'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'U002'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'U002'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'U002'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'U002'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'U002'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'U002'
                                         THEN VW8.StatValueShortDesc
                                    END AS MOTOROCCUPATIONCOD ,
                                    CASE WHEN VW.StatTypeCode = 'U003'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'U003'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'U003'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'U003'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'U003'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'U003'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'U003'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'U003'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'U003'
                                         THEN VW8.StatValueShortDesc
                                    END AS AHOCCUPATIONCODE ,
                                    CASE WHEN VW.StatTypeCode = 'VSTA'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'VSTA'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'VSTA'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'VSTA'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'VSTA'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'VSTA'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'VSTA'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'VSTA'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'VSTA'
                                         THEN VW8.StatValueShortDesc
                                    END AS VEHICLESTATUS ,
                                    CASE WHEN VW.StatTypeCode = 'W001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'W001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'W001'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'W001'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'W001'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'W001'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'W001'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'W001'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'W001'
                                         THEN VW8.StatValueShortDesc
                                    END AS ECCLASSIFICATION ,
                                    p.quot_no AS QUOTATIONNUMBER ,
                                    p.acno1 AS BILLINGACCOUNTNUMBER ,
                                    p.finint AS FINANCIALINTERESTREFERENCE ,
                                    p.cedces AS CEDINGCOMPANYCESSIONNUMBER ,
                                    p.cedsi AS CEDINGCOMPANYSUMINSURED ,
                                    RANK() OVER ( PARTITION BY p.policy,
                                                  p.rencnt ORDER BY p.endcnt DESC ) AS rnk
                          FROM      AW_SRC.premium_hongkong.uwm100 p
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW ON SUBSTRING(p.styp20,
                                                              1, 4) = VW.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              1, 4) = VW.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW1 ON SUBSTRING(p.styp20,
                                                              5, 4) = VW1.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              5, 4) = VW1.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW2 ON SUBSTRING(p.styp20,
                                                              9, 4) = VW2.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              9, 4) = VW2.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW3 ON SUBSTRING(p.styp20,
                                                              13, 4) = VW3.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              13, 4) = VW3.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW4 ON SUBSTRING(p.styp20,
                                                              17, 4) = VW4.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              17, 4) = VW4.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW5 ON SUBSTRING(p.styp20,
                                                              21, 4) = VW5.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              21, 4) = VW5.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW6 ON SUBSTRING(p.styp20,
                                                              25, 4) = VW6.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              25, 4) = VW6.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW7 ON SUBSTRING(p.styp20,
                                                              29, 4) = VW7.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              29, 4) = VW7.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW8 ON SUBSTRING(p.styp20,
                                                              33, 4) = VW8.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              33, 4) = VW8.StatValueCode
                          WHERE     1 = 1
                                    AND p.policy NOT IN (
                                    SELECT  policy
                                    FROM    AW_SRC.premium_hongkong.excluded_policies )
                        ) AS a
                WHERE   rnk = 1

                UNION ALL

				/*--Facultative RI policy Code--*/
                SELECT  PolicyCode ,
                        RELEASEDFLAG ,
                        ESTATECODE ,
                        AGEOFBLDG ,
                        ANNRENTALAMT ,
                        TYPEOFCOMMODITY ,
                        PACKING ,
                        METHODOFTRANSIT ,
                        PORTOFLOADING ,
                        PORTOFDISCHARGE ,
                        INTERESTCATEGORY ,
                        DECLARATION ,
                        LOCALGMTTIMES ,
                        NATUREOFHULL ,
                        WARFLAG ,
                        WORKS ,
                        NOOFTYPHOONSEASON ,
                        INDUSTRIALGROUPINGS ,
                        INCLBOILEREXPL ,
                        FOLLOWEDBY ,
                        COMPUTEREQUIPMENT ,
                        MAINTANEOUSPERIOD ,
                        ESTIMATEDANNUALPRM ,
                        PAYMENTGATEWAY ,
                        EPOLICY ,
                        ADDITIONALPERILS ,
                        BUSINESSSECTORS ,
                        EVENTTYPE ,
                        MANUTRAVELGROUPDIS ,
                        NCDTYPE ,
                        ONEWAYTRAVEL ,
                        POWERNONPOWER ,
                        RENEWALNEWBUSINESS ,
                        REASONOFCANCEL ,
                        REASONFORTHISTX ,
                        REVIEWANDREFER ,
                        RENEWABLESBIZ ,
                        PROFESSIONS ,
                        TENANTSOCCUPATION ,
                        TYPEOFONLINEPOL ,
                        OCCUPATIONCODE ,
                        MOTOROCCUPATIONCOD ,
                        AHOCCUPATIONCODE ,
                        VEHICLESTATUS ,
                        ECCLASSIFICATION ,
                        QUOTATIONNUMBER ,
                        BILLINGACCOUNTNUMBER ,
                        FINANCIALINTERESTREFERENCE ,
                        CEDINGCOMPANYCESSIONNUMBER ,
                        CEDINGCOMPANYSUMINSURED ,
                        @source_key
                FROM    ( SELECT    'RI_' + LTRIM(RTRIM(p.policy)) + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    CASE WHEN p.releas = 1 THEN 'Y'
                                         WHEN p.releas = 0 THEN 'N'
                                    END AS RELEASEDFLAG ,
                                    CASE WHEN VW.StatTypeCode = 'A001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'A001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'A001'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'A001'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'A001'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'A001'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'A001'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'A001'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'A001'
                                         THEN VW8.StatValueShortDesc
                                    END AS ESTATECODE ,
                                    CASE WHEN VW.StatTypeCode = 'A002'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'A002'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'A002'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'A002'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'A002'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'A002'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'A002'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'A002'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'A002'
                                         THEN VW8.StatValueShortDesc
                                    END AS AGEOFBLDG ,
                                    CASE WHEN VW.StatTypeCode = 'A003'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'A003'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'A003'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'A003'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'A003'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'A003'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'A003'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'A003'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'A003'
                                         THEN VW8.StatValueShortDesc
                                    END AS ANNRENTALAMT ,
                                    CASE WHEN VW.StatTypeCode = 'CC01'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC01'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC01'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC01'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC01'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC01'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC01'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC01'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC01'
                                         THEN VW8.StatValueShortDesc
                                    END AS TYPEOFCOMMODITY ,
                                    CASE WHEN VW.StatTypeCode = 'CC02'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC02'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC02'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC02'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC02'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC02'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC02'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC02'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC02'
                                         THEN VW8.StatValueShortDesc
                                    END AS PACKING ,
                                    CASE WHEN VW.StatTypeCode = 'CC03'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC03'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC03'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC03'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC03'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC03'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC03'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC03'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC03'
                                         THEN VW8.StatValueShortDesc
                                    END AS METHODOFTRANSIT ,
                                    CASE WHEN VW.StatTypeCode = 'CC04'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC04'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC04'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC04'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC04'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC04'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC04'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC04'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC04'
                                         THEN VW8.StatValueShortDesc
                                    END AS PORTOFLOADING ,
                                    CASE WHEN VW.StatTypeCode = 'CC05'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC05'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC05'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC05'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC05'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC05'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC05'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC05'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC05'
                                         THEN VW8.StatValueShortDesc
                                    END AS PORTOFDISCHARGE ,
                                    CASE WHEN VW.StatTypeCode = 'CC06'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC06'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC06'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC06'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC06'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC06'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC06'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC06'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC06'
                                         THEN VW8.StatValueShortDesc
                                    END AS INTERESTCATEGORY ,
                                    CASE WHEN VW.StatTypeCode = 'CC07'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC07'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC07'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC07'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC07'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC07'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC07'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC07'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC07'
                                         THEN VW8.StatValueShortDesc
                                    END AS DECLARATION ,
                                    CASE WHEN VW.StatTypeCode = 'CM01'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CM01'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CM01'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CM01'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CM01'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CM01'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CM01'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CM01'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CM01'
                                         THEN VW8.StatValueShortDesc
                                    END AS LOCALGMTTIMES ,
                                    CASE WHEN VW.StatTypeCode = 'CM02'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CM02'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CM02'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CM02'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CM02'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CM02'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CM02'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CM02'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CM02'
                                         THEN VW8.StatValueShortDesc
                                    END AS NATUREOFHULL ,
                                    CASE WHEN VW.StatTypeCode = 'CM03'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CM03'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CM03'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CM03'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CM03'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CM03'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CM03'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CM03'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CM03'
                                         THEN VW8.StatValueShortDesc
                                    END AS WARFLAG ,
                                    CASE WHEN VW.StatTypeCode = 'E001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E001'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E001'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E001'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E001'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E001'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E001'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E001'
                                         THEN VW8.StatValueShortDesc
                                    END AS WORKS ,
                                    CASE WHEN VW.StatTypeCode = 'E002'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E002'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E002'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E002'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E002'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E002'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E002'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E002'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E002'
                                         THEN VW8.StatValueShortDesc
                                    END AS NOOFTYPHOONSEASON ,
                                    CASE WHEN VW.StatTypeCode = 'E003'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E003'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E003'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E003'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E003'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E003'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E003'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E003'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E003'
                                         THEN VW8.StatValueShortDesc
                                    END AS INDUSTRIALGROUPINGS ,
                                    CASE WHEN VW.StatTypeCode = 'E004'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E004'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E004'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E004'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E004'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E004'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E004'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E004'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E004'
                                         THEN VW8.StatValueShortDesc
                                    END AS INCLBOILEREXPL ,
                                    CASE WHEN VW.StatTypeCode = 'E005'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E005'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E005'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E005'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E005'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E005'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E005'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E005'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E005'
                                         THEN VW8.StatValueShortDesc
                                    END AS FOLLOWEDBY ,
                                    CASE WHEN VW.StatTypeCode = 'E006'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E006'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E006'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E006'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E006'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E006'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E006'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E006'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E006'
                                         THEN VW8.StatValueShortDesc
                                    END AS COMPUTEREQUIPMENT ,
                                    CASE WHEN VW.StatTypeCode = 'E007'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E007'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E007'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E007'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E007'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E007'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E007'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E007'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E007'
                                         THEN VW8.StatValueShortDesc
                                    END AS MAINTANEOUSPERIOD ,
                                    CASE WHEN VW.StatTypeCode = 'EEAP'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'EEAP'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'EEAP'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'EEAP'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'EEAP'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'EEAP'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'EEAP'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'EEAP'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'EEAP'
                                         THEN VW8.StatValueShortDesc
                                    END AS ESTIMATEDANNUALPRM ,
                                    CASE WHEN VW.StatTypeCode = 'EPAY'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'EPAY'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'EPAY'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'EPAY'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'EPAY'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'EPAY'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'EPAY'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'EPAY'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'EPAY'
                                         THEN VW8.StatValueShortDesc
                                    END AS PAYMENTGATEWAY ,
                                    CASE WHEN VW.StatTypeCode = 'EPOL'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'EPOL'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'EPOL'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'EPOL'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'EPOL'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'EPOL'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'EPOL'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'EPOL'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'EPOL'
                                         THEN VW8.StatValueShortDesc
                                    END AS EPOLICY ,
                                    CASE WHEN VW.StatTypeCode = 'F001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'F001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'F001'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'F001'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'F001'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'F001'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'F001'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'F001'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'F001'
                                         THEN VW8.StatValueShortDesc
                                    END AS ADDITIONALPERILS ,
                                    CASE WHEN VW.StatTypeCode = 'F007'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'F007'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'F007'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'F007'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'F007'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'F007'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'F007'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'F007'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'F007'
                                         THEN VW8.StatValueShortDesc
                                    END AS BUSINESSSECTORS ,
                                    CASE WHEN VW.StatTypeCode = 'IEEV'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'IEEV'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'IEEV'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'IEEV'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'IEEV'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'IEEV'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'IEEV'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'IEEV'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'IEEV'
                                         THEN VW8.StatValueShortDesc
                                    END AS EVENTTYPE ,
                                    CASE WHEN VW.StatTypeCode = 'MLGD'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'MLGD'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'MLGD'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'MLGD'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'MLGD'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'MLGD'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'MLGD'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'MLGD'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'MLGD'
                                         THEN VW8.StatValueShortDesc
                                    END AS MANUTRAVELGROUPDIS ,
                                    CASE WHEN VW.StatTypeCode = 'NCDT'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'NCDT'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'NCDT'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'NCDT'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'NCDT'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'NCDT'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'NCDT'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'NCDT'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'NCDT'
                                         THEN VW8.StatValueShortDesc
                                    END AS NCDTYPE ,
                                    CASE WHEN VW.StatTypeCode = 'OWTL'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'OWTL'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'OWTL'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'OWTL'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'OWTL'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'OWTL'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'OWTL'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'OWTL'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'OWTL'
                                         THEN VW8.StatValueShortDesc
                                    END AS ONEWAYTRAVEL ,
                                    CASE WHEN VW.StatTypeCode = 'PWER'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'PWER'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'PWER'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'PWER'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'PWER'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'PWER'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'PWER'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'PWER'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'PWER'
                                         THEN VW8.StatValueShortDesc
                                    END AS POWERNONPOWER ,
                                    CASE WHEN VW.StatTypeCode = 'R/N'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'R/N'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'R/N'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'R/N'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'R/N'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'R/N'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'R/N'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'R/N'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'R/N'
                                         THEN VW8.StatValueShortDesc
                                    END AS RENEWALNEWBUSINESS ,
                                    CASE WHEN VW.StatTypeCode = 'REAS'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'REAS'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'REAS'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'REAS'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'REAS'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'REAS'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'REAS'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'REAS'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'REAS'
                                         THEN VW8.StatValueShortDesc
                                    END AS REASONOFCANCEL ,
                                    CASE WHEN VW.StatTypeCode = 'REAT'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'REAT'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'REAT'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'REAT'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'REAT'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'REAT'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'REAT'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'REAT'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'REAT'
                                         THEN VW8.StatValueShortDesc
                                    END AS REASONFORTHISTX ,
                                    CASE WHEN VW.StatTypeCode = 'RNRF'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'RNRF'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'RNRF'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'RNRF'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'RNRF'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'RNRF'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'RNRF'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'RNRF'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'RNRF'
                                         THEN VW8.StatValueShortDesc
                                    END AS REVIEWANDREFER ,
                                    CASE WHEN VW.StatTypeCode = 'RNWB'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'RNWB'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'RNWB'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'RNWB'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'RNWB'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'RNWB'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'RNWB'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'RNWB'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'RNWB'
                                         THEN VW8.StatValueShortDesc
                                    END AS RENEWABLESBIZ ,
                                    CASE WHEN VW.StatTypeCode = 'S001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'S001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'S001'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'S001'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'S001'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'S001'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'S001'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'S001'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'S001'
                                         THEN VW8.StatValueShortDesc
                                    END AS PROFESSIONS ,
                                    CASE WHEN VW.StatTypeCode = 'S002'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'S002'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'S002'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'S002'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'S002'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'S002'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'S002'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'S002'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'S002'
                                         THEN VW8.StatValueShortDesc
                                    END AS TENANTSOCCUPATION ,
                                    CASE WHEN VW.StatTypeCode = 'TOOP'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'TOOP'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'TOOP'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'TOOP'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'TOOP'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'TOOP'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'TOOP'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'TOOP'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'TOOP'
                                         THEN VW8.StatValueShortDesc
                                    END AS TYPEOFONLINEPOL ,
                                    CASE WHEN VW.StatTypeCode = 'U001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'U001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'U001'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'U001'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'U001'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'U001'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'U001'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'U001'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'U001'
                                         THEN VW8.StatValueShortDesc
                                    END AS OCCUPATIONCODE ,
                                    CASE WHEN VW.StatTypeCode = 'U002'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'U002'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'U002'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'U002'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'U002'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'U002'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'U002'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'U002'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'U002'
                                         THEN VW8.StatValueShortDesc
                                    END AS MOTOROCCUPATIONCOD ,
                                    CASE WHEN VW.StatTypeCode = 'U003'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'U003'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'U003'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'U003'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'U003'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'U003'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'U003'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'U003'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'U003'
                                         THEN VW8.StatValueShortDesc
                                    END AS AHOCCUPATIONCODE ,
                                    CASE WHEN VW.StatTypeCode = 'VSTA'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'VSTA'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'VSTA'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'VSTA'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'VSTA'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'VSTA'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'VSTA'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'VSTA'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'VSTA'
                                         THEN VW8.StatValueShortDesc
                                    END AS VEHICLESTATUS ,
                                    CASE WHEN VW.StatTypeCode = 'W001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'W001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'W001'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'W001'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'W001'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'W001'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'W001'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'W001'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'W001'
                                         THEN VW8.StatValueShortDesc
                                    END AS ECCLASSIFICATION ,
                                    p.quot_no AS QUOTATIONNUMBER ,
                                    p.acno1 AS BILLINGACCOUNTNUMBER ,
                                    p.finint AS FINANCIALINTERESTREFERENCE ,
                                    p.cedces AS CEDINGCOMPANYCESSIONNUMBER ,
                                    p.cedsi AS CEDINGCOMPANYSUMINSURED ,
                                    RANK() OVER ( PARTITION BY p.policy,
                                                  p.rencnt ORDER BY p.endcnt DESC ) AS rnk
                          FROM      AW_SRC.premium_hongkong.uwm100 p
                                    INNER JOIN #ri_policies ri ON ri.policy = p.policy
                                                              AND ri.rencnt = p.rencnt
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW ON SUBSTRING(p.styp20,
                                                              1, 4) = VW.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              1, 4) = VW.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW1 ON SUBSTRING(p.styp20,
                                                              5, 4) = VW1.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              5, 4) = VW1.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW2 ON SUBSTRING(p.styp20,
                                                              9, 4) = VW2.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              9, 4) = VW2.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW3 ON SUBSTRING(p.styp20,
                                                              13, 4) = VW3.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              13, 4) = VW3.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW4 ON SUBSTRING(p.styp20,
                                                              17, 4) = VW4.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              17, 4) = VW4.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW5 ON SUBSTRING(p.styp20,
                                                              21, 4) = VW5.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              21, 4) = VW5.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW6 ON SUBSTRING(p.styp20,
                                                              25, 4) = VW6.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              25, 4) = VW6.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW7 ON SUBSTRING(p.styp20,
                                                              29, 4) = VW7.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              29, 4) = VW7.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW8 ON SUBSTRING(p.styp20,
                                                              33, 4) = VW8.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              33, 4) = VW8.StatValueCode
                          WHERE     1 = 1
                                    AND ri.PolicyCodeType = 'FNP'
                                    AND p.policy NOT IN (
                                    SELECT  policy
                                    FROM    AW_SRC.premium_hongkong.excluded_policies )
                        ) AS a
                WHERE   rnk = 1

                UNION ALL
				
				/*--Treaty RI policy Code--*/
                SELECT  PolicyCode ,
                        RELEASEDFLAG ,
                        ESTATECODE ,
                        AGEOFBLDG ,
                        ANNRENTALAMT ,
                        TYPEOFCOMMODITY ,
                        PACKING ,
                        METHODOFTRANSIT ,
                        PORTOFLOADING ,
                        PORTOFDISCHARGE ,
                        INTERESTCATEGORY ,
                        DECLARATION ,
                        LOCALGMTTIMES ,
                        NATUREOFHULL ,
                        WARFLAG ,
                        WORKS ,
                        NOOFTYPHOONSEASON ,
                        INDUSTRIALGROUPINGS ,
                        INCLBOILEREXPL ,
                        FOLLOWEDBY ,
                        COMPUTEREQUIPMENT ,
                        MAINTANEOUSPERIOD ,
                        ESTIMATEDANNUALPRM ,
                        PAYMENTGATEWAY ,
                        EPOLICY ,
                        ADDITIONALPERILS ,
                        BUSINESSSECTORS ,
                        EVENTTYPE ,
                        MANUTRAVELGROUPDIS ,
                        NCDTYPE ,
                        ONEWAYTRAVEL ,
                        POWERNONPOWER ,
                        RENEWALNEWBUSINESS ,
                        REASONOFCANCEL ,
                        REASONFORTHISTX ,
                        REVIEWANDREFER ,
                        RENEWABLESBIZ ,
                        PROFESSIONS ,
                        TENANTSOCCUPATION ,
                        TYPEOFONLINEPOL ,
                        OCCUPATIONCODE ,
                        MOTOROCCUPATIONCOD ,
                        AHOCCUPATIONCODE ,
                        VEHICLESTATUS ,
                        ECCLASSIFICATION ,
                        QUOTATIONNUMBER ,
                        BILLINGACCOUNTNUMBER ,
                        FINANCIALINTERESTREFERENCE ,
                        CEDINGCOMPANYCESSIONNUMBER ,
                        CEDINGCOMPANYSUMINSURED ,
                        @source_key
                FROM    ( SELECT    'RI_TTY_' + LTRIM(RTRIM(p.policy)) + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    CASE WHEN p.releas = 1 THEN 'Y'
                                         WHEN p.releas = 0 THEN 'N'
                                    END AS RELEASEDFLAG ,
                                    CASE WHEN VW.StatTypeCode = 'A001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'A001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'A001'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'A001'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'A001'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'A001'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'A001'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'A001'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'A001'
                                         THEN VW8.StatValueShortDesc
                                    END AS ESTATECODE ,
                                    CASE WHEN VW.StatTypeCode = 'A002'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'A002'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'A002'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'A002'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'A002'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'A002'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'A002'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'A002'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'A002'
                                         THEN VW8.StatValueShortDesc
                                    END AS AGEOFBLDG ,
                                    CASE WHEN VW.StatTypeCode = 'A003'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'A003'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'A003'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'A003'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'A003'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'A003'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'A003'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'A003'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'A003'
                                         THEN VW8.StatValueShortDesc
                                    END AS ANNRENTALAMT ,
                                    CASE WHEN VW.StatTypeCode = 'CC01'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC01'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC01'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC01'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC01'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC01'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC01'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC01'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC01'
                                         THEN VW8.StatValueShortDesc
                                    END AS TYPEOFCOMMODITY ,
                                    CASE WHEN VW.StatTypeCode = 'CC02'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC02'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC02'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC02'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC02'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC02'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC02'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC02'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC02'
                                         THEN VW8.StatValueShortDesc
                                    END AS PACKING ,
                                    CASE WHEN VW.StatTypeCode = 'CC03'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC03'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC03'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC03'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC03'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC03'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC03'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC03'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC03'
                                         THEN VW8.StatValueShortDesc
                                    END AS METHODOFTRANSIT ,
                                    CASE WHEN VW.StatTypeCode = 'CC04'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC04'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC04'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC04'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC04'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC04'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC04'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC04'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC04'
                                         THEN VW8.StatValueShortDesc
                                    END AS PORTOFLOADING ,
                                    CASE WHEN VW.StatTypeCode = 'CC05'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC05'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC05'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC05'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC05'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC05'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC05'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC05'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC05'
                                         THEN VW8.StatValueShortDesc
                                    END AS PORTOFDISCHARGE ,
                                    CASE WHEN VW.StatTypeCode = 'CC06'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC06'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC06'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC06'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC06'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC06'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC06'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC06'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC06'
                                         THEN VW8.StatValueShortDesc
                                    END AS INTERESTCATEGORY ,
                                    CASE WHEN VW.StatTypeCode = 'CC07'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CC07'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CC07'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CC07'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CC07'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CC07'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CC07'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CC07'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CC07'
                                         THEN VW8.StatValueShortDesc
                                    END AS DECLARATION ,
                                    CASE WHEN VW.StatTypeCode = 'CM01'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CM01'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CM01'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CM01'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CM01'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CM01'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CM01'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CM01'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CM01'
                                         THEN VW8.StatValueShortDesc
                                    END AS LOCALGMTTIMES ,
                                    CASE WHEN VW.StatTypeCode = 'CM02'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CM02'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CM02'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CM02'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CM02'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CM02'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CM02'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CM02'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CM02'
                                         THEN VW8.StatValueShortDesc
                                    END AS NATUREOFHULL ,
                                    CASE WHEN VW.StatTypeCode = 'CM03'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'CM03'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'CM03'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'CM03'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'CM03'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'CM03'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'CM03'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'CM03'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'CM03'
                                         THEN VW8.StatValueShortDesc
                                    END AS WARFLAG ,
                                    CASE WHEN VW.StatTypeCode = 'E001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E001'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E001'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E001'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E001'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E001'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E001'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E001'
                                         THEN VW8.StatValueShortDesc
                                    END AS WORKS ,
                                    CASE WHEN VW.StatTypeCode = 'E002'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E002'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E002'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E002'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E002'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E002'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E002'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E002'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E002'
                                         THEN VW8.StatValueShortDesc
                                    END AS NOOFTYPHOONSEASON ,
                                    CASE WHEN VW.StatTypeCode = 'E003'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E003'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E003'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E003'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E003'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E003'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E003'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E003'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E003'
                                         THEN VW8.StatValueShortDesc
                                    END AS INDUSTRIALGROUPINGS ,
                                    CASE WHEN VW.StatTypeCode = 'E004'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E004'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E004'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E004'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E004'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E004'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E004'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E004'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E004'
                                         THEN VW8.StatValueShortDesc
                                    END AS INCLBOILEREXPL ,
                                    CASE WHEN VW.StatTypeCode = 'E005'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E005'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E005'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E005'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E005'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E005'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E005'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E005'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E005'
                                         THEN VW8.StatValueShortDesc
                                    END AS FOLLOWEDBY ,
                                    CASE WHEN VW.StatTypeCode = 'E006'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E006'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E006'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E006'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E006'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E006'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E006'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E006'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E006'
                                         THEN VW8.StatValueShortDesc
                                    END AS COMPUTEREQUIPMENT ,
                                    CASE WHEN VW.StatTypeCode = 'E007'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'E007'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'E007'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'E007'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'E007'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'E007'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'E007'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'E007'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'E007'
                                         THEN VW8.StatValueShortDesc
                                    END AS MAINTANEOUSPERIOD ,
                                    CASE WHEN VW.StatTypeCode = 'EEAP'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'EEAP'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'EEAP'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'EEAP'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'EEAP'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'EEAP'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'EEAP'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'EEAP'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'EEAP'
                                         THEN VW8.StatValueShortDesc
                                    END AS ESTIMATEDANNUALPRM ,
                                    CASE WHEN VW.StatTypeCode = 'EPAY'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'EPAY'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'EPAY'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'EPAY'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'EPAY'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'EPAY'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'EPAY'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'EPAY'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'EPAY'
                                         THEN VW8.StatValueShortDesc
                                    END AS PAYMENTGATEWAY ,
                                    CASE WHEN VW.StatTypeCode = 'EPOL'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'EPOL'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'EPOL'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'EPOL'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'EPOL'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'EPOL'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'EPOL'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'EPOL'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'EPOL'
                                         THEN VW8.StatValueShortDesc
                                    END AS EPOLICY ,
                                    CASE WHEN VW.StatTypeCode = 'F001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'F001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'F001'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'F001'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'F001'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'F001'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'F001'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'F001'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'F001'
                                         THEN VW8.StatValueShortDesc
                                    END AS ADDITIONALPERILS ,
                                    CASE WHEN VW.StatTypeCode = 'F007'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'F007'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'F007'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'F007'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'F007'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'F007'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'F007'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'F007'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'F007'
                                         THEN VW8.StatValueShortDesc
                                    END AS BUSINESSSECTORS ,
                                    CASE WHEN VW.StatTypeCode = 'IEEV'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'IEEV'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'IEEV'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'IEEV'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'IEEV'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'IEEV'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'IEEV'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'IEEV'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'IEEV'
                                         THEN VW8.StatValueShortDesc
                                    END AS EVENTTYPE ,
                                    CASE WHEN VW.StatTypeCode = 'MLGD'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'MLGD'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'MLGD'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'MLGD'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'MLGD'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'MLGD'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'MLGD'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'MLGD'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'MLGD'
                                         THEN VW8.StatValueShortDesc
                                    END AS MANUTRAVELGROUPDIS ,
                                    CASE WHEN VW.StatTypeCode = 'NCDT'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'NCDT'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'NCDT'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'NCDT'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'NCDT'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'NCDT'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'NCDT'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'NCDT'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'NCDT'
                                         THEN VW8.StatValueShortDesc
                                    END AS NCDTYPE ,
                                    CASE WHEN VW.StatTypeCode = 'OWTL'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'OWTL'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'OWTL'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'OWTL'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'OWTL'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'OWTL'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'OWTL'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'OWTL'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'OWTL'
                                         THEN VW8.StatValueShortDesc
                                    END AS ONEWAYTRAVEL ,
                                    CASE WHEN VW.StatTypeCode = 'PWER'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'PWER'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'PWER'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'PWER'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'PWER'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'PWER'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'PWER'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'PWER'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'PWER'
                                         THEN VW8.StatValueShortDesc
                                    END AS POWERNONPOWER ,
                                    CASE WHEN VW.StatTypeCode = 'R/N'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'R/N'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'R/N'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'R/N'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'R/N'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'R/N'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'R/N'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'R/N'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'R/N'
                                         THEN VW8.StatValueShortDesc
                                    END AS RENEWALNEWBUSINESS ,
                                    CASE WHEN VW.StatTypeCode = 'REAS'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'REAS'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'REAS'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'REAS'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'REAS'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'REAS'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'REAS'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'REAS'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'REAS'
                                         THEN VW8.StatValueShortDesc
                                    END AS REASONOFCANCEL ,
                                    CASE WHEN VW.StatTypeCode = 'REAT'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'REAT'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'REAT'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'REAT'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'REAT'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'REAT'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'REAT'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'REAT'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'REAT'
                                         THEN VW8.StatValueShortDesc
                                    END AS REASONFORTHISTX ,
                                    CASE WHEN VW.StatTypeCode = 'RNRF'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'RNRF'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'RNRF'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'RNRF'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'RNRF'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'RNRF'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'RNRF'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'RNRF'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'RNRF'
                                         THEN VW8.StatValueShortDesc
                                    END AS REVIEWANDREFER ,
                                    CASE WHEN VW.StatTypeCode = 'RNWB'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'RNWB'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'RNWB'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'RNWB'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'RNWB'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'RNWB'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'RNWB'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'RNWB'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'RNWB'
                                         THEN VW8.StatValueShortDesc
                                    END AS RENEWABLESBIZ ,
                                    CASE WHEN VW.StatTypeCode = 'S001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'S001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'S001'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'S001'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'S001'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'S001'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'S001'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'S001'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'S001'
                                         THEN VW8.StatValueShortDesc
                                    END AS PROFESSIONS ,
                                    CASE WHEN VW.StatTypeCode = 'S002'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'S002'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'S002'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'S002'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'S002'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'S002'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'S002'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'S002'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'S002'
                                         THEN VW8.StatValueShortDesc
                                    END AS TENANTSOCCUPATION ,
                                    CASE WHEN VW.StatTypeCode = 'TOOP'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'TOOP'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'TOOP'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'TOOP'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'TOOP'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'TOOP'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'TOOP'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'TOOP'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'TOOP'
                                         THEN VW8.StatValueShortDesc
                                    END AS TYPEOFONLINEPOL ,
                                    CASE WHEN VW.StatTypeCode = 'U001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'U001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'U001'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'U001'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'U001'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'U001'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'U001'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'U001'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'U001'
                                         THEN VW8.StatValueShortDesc
                                    END AS OCCUPATIONCODE ,
                                    CASE WHEN VW.StatTypeCode = 'U002'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'U002'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'U002'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'U002'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'U002'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'U002'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'U002'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'U002'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'U002'
                                         THEN VW8.StatValueShortDesc
                                    END AS MOTOROCCUPATIONCOD ,
                                    CASE WHEN VW.StatTypeCode = 'U003'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'U003'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'U003'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'U003'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'U003'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'U003'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'U003'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'U003'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'U003'
                                         THEN VW8.StatValueShortDesc
                                    END AS AHOCCUPATIONCODE ,
                                    CASE WHEN VW.StatTypeCode = 'VSTA'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'VSTA'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'VSTA'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'VSTA'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'VSTA'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'VSTA'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'VSTA'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'VSTA'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'VSTA'
                                         THEN VW8.StatValueShortDesc
                                    END AS VEHICLESTATUS ,
                                    CASE WHEN VW.StatTypeCode = 'W001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'W001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'W001'
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 'W001'
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 'W001'
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 'W001'
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 'W001'
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 'W001'
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 'W001'
                                         THEN VW8.StatValueShortDesc
                                    END AS ECCLASSIFICATION ,
                                    p.quot_no AS QUOTATIONNUMBER ,
                                    p.acno1 AS BILLINGACCOUNTNUMBER ,
                                    p.finint AS FINANCIALINTERESTREFERENCE ,
                                    p.cedces AS CEDINGCOMPANYCESSIONNUMBER ,
                                    p.cedsi AS CEDINGCOMPANYSUMINSURED ,
                                    RANK() OVER ( PARTITION BY p.policy,
                                                  p.rencnt ORDER BY p.endcnt DESC ) AS rnk
                          FROM      AW_SRC.premium_hongkong.uwm100 p
                                    INNER JOIN #ri_policies ri ON ri.policy = p.policy
                                                              AND ri.rencnt = p.rencnt
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW ON SUBSTRING(p.styp20,
                                                              1, 4) = VW.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              1, 4) = VW.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW1 ON SUBSTRING(p.styp20,
                                                              5, 4) = VW1.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              5, 4) = VW1.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW2 ON SUBSTRING(p.styp20,
                                                              9, 4) = VW2.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              9, 4) = VW2.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW3 ON SUBSTRING(p.styp20,
                                                              13, 4) = VW3.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              13, 4) = VW3.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW4 ON SUBSTRING(p.styp20,
                                                              17, 4) = VW4.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              17, 4) = VW4.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW5 ON SUBSTRING(p.styp20,
                                                              21, 4) = VW5.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              21, 4) = VW5.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW6 ON SUBSTRING(p.styp20,
                                                              25, 4) = VW6.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              25, 4) = VW6.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW7 ON SUBSTRING(p.styp20,
                                                              29, 4) = VW7.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              29, 4) = VW7.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW8 ON SUBSTRING(p.styp20,
                                                              33, 4) = VW8.StatTypeCode
                                                              AND SUBSTRING(p.sval20,
                                                              33, 4) = VW8.StatValueCode
                          WHERE     1 = 1
                                    AND ri.PolicyCodeType = 'TTY'
                                    AND p.policy NOT IN (
                                    SELECT  policy
                                    FROM    AW_SRC.premium_hongkong.excluded_policies )
                        ) AS a
                WHERE   rnk = 1;			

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
