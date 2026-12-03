-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_additional_claim_fields_HK


CREATE PROCEDURE dbo.usp_load_additional_claim_fields_HK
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
        
        DELETE  EDW_Staging.dbo.additional_claim_fields
        WHERE   source_key = @source_key; 

IF EXISTS ( SELECT  *
            FROM    tempdb.dbo.sysobjects
            WHERE   id = OBJECT_ID('TEMPDB.DBO.#TEMP') )
    DROP TABLE #TEMP;

SELECT  DISTINCT
        A.CLM_CD ,
        A.CLM_NAME ,
        A.MSTR_PLCY_CD ,
        A.STATTYPECODE ,
        A.STATVALCODE ,
        A.UnderwritingYear ,
        A.OpenCoverMasterPolicy ,
        A.CoverExpiryDate ,
        A.TimeofLoss ,
        A.EntryTime ,
        A.Reciprocal ,
        A.CedingCompanyCessionNumber ,
        A.CedingCompanyClaim ,
        A.Coinsurance ,
        A.BillCoinsurerShare ,
        A.CoinsurancePercentage ,
        A.ICNo ,
        A.OldICNo ,
        A.Vehicle_Vessel ,
        A.VesselNo
INTO    #TEMP
FROM    ( SELECT DISTINCT
                    CASE WHEN CLM120.loss2 = ' '
                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(CLM100.claim)))
                              + '-'
                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.clmant)))
                              + '-'
                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.loss)))
                              + '-' + 'X'
                         WHEN CLM120.claim IS NULL
                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(CLM100.claim)))
                              + '-' + 'X' + '-' + 'X' + '-' + 'X'
                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(CLM100.claim)))
                              + '-'
                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.clmant)))
                              + '-'
                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.loss)))
                              + '-'
                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.loss2)))
                    END AS CLM_CD ,
                    CASE WHEN CLM100.loss1 = ' ' THEN '-9999'
                         ELSE CLM100.loss1 + CLM100.loss2 + CLM100.loss3
                    END AS CLM_NAME ,
                    CASE WHEN CLM120.loss2 = ' '
                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(CLM100.claim)))
                              + '-'
                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.clmant)))
                              + '-'
                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.loss)))
                              + '-' + 'X'
                         WHEN CLM120.claim IS NULL
                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(CLM100.claim)))
                              + '-' + 'X' + '-' + 'X' + '-' + 'X'
                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(CLM100.claim)))
                              + '-'
                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.clmant)))
                              + '-'
                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.loss)))
                              + '-'
                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.loss2)))
                    END AS CLM_MST_REF ,
                    CLM100.policy + '_' + CAST(CLM100.rencnt AS VARCHAR(2)) AS MSTR_PLCY_CD ,
                    CLM100.styp20 AS STATTYPECODE ,
                    CLM100.sval20 AS STATVALCODE ,
                    CLM100.undyr AS UnderwritingYear ,
                    CLM100.opnpol AS OpenCoverMasterPolicy ,
                    CLM100.expdat AS CoverExpiryDate ,
                    CLM100.lostim AS TimeofLoss ,
                    CLM100.enttim AS EntryTime ,
                    CLM100.recip AS Reciprocal ,
                    CLM100.cedces AS CedingCompanyCessionNumber ,
                    CLM100.cedclm AS CedingCompanyClaim ,
                    CLM100.coins AS Coinsurance ,
                    CLM100.billco AS BillCoinsurerShare ,
                    CLM100.co_per AS CoinsurancePercentage ,
                    CLM100.icno AS ICNo ,
                    CLM100.oldic AS OldICNo ,
                    CLM100.vehves AS Vehicle_Vessel ,
                    CLM100.vesno AS VesselNo
          FROM      AW_SRC.premium_hongkong.clm100 CLM100
                    LEFT JOIN AW_SRC.premium_hongkong.clm120 CLM120 ON CLM100.claim = CLM120.claim
        ) A;

INSERT  INTO dbo.additional_claim_fields
        ( CLM_CD ,
          CLM_NAME ,
          MSTR_PLCY_CD ,
          ESTATECODE ,
          AGEOFBLDG ,
          ANNRENTALAMT ,
          CLAIMSECTION ,
          LARGECLAIM ,
          CATASTROPHE ,
          EXGRATIAPAYMENT ,
          DRIVERSAGEHK ,
          DRIVERSEXPERIENCE ,
          CLAIMDECLINE ,
          FRAUDCLAIM ,
          AGENTSINVOLVED ,
          TYPEOFACCIDENT ,
          ACCIDENTLOCATION ,
          LEGALCASE ,
          RECOVERYCASE ,
          MOTORCAUSE ,
          MEDIATIONCASE ,
          PSYCHIATRICIMPAIRMT ,
          SPECIALEVENT ,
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
          DRVIODATAEXTRACT ,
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
          SPRINKLER ,
          REMOTESITE ,
          FLOORINDICATOR ,
          BUSINESSSECTORS ,
          EVENTTYPE ,
          TERRITORYLIMIT ,
          HAZARDGROUP ,
          MANUTRAVELGROUPDIS ,
          NCDTYPE ,
          ONEWAYTRAVEL ,
          POWERNONPOWER ,
          RENEWALNEWBUSINESS ,
          REASONOFCANCEL ,
          REASONFORTHISTX ,
          REVIEWREFERHK ,
          RENEWABLESBIZ ,
          PROFESSIONS ,
          TENANTSOCCUPATION ,
          TYPEOFONLINEPOL ,
          OCCUPATIONCODE ,
          MOTOROCCUPATIONCOD ,
          AHOCCUPATIONCODE ,
          ALARMTYPE ,
          VEHICLESTATUS ,
          ECCLASSIFICATION ,
          UNDERWRITINGYEAR ,
          OPENCOVERMASTERPOLICY ,
          COVEREXPIRYDATE ,
          TIMEOFLOSS ,
          ENTRYTIME ,
          RECIPROCAL ,
          CEDINGCOMPANYCESSIONNUMBER ,
          CEDINGCOMPANYCLAIM ,
          COINSURANCE ,
          BILLCOINSURERSHARE ,
          COINSURANCEPERCENTAGE ,
          ICNO ,
          OLDICNO ,
          VEHICLE_VESSEL ,
          VESSELNO ,
		  SOURCE_KEY
        )
        SELECT  T.CLM_CD ,
                T.CLM_NAME ,
                T.MSTR_PLCY_CD ,
                CASE WHEN VW.STATTYPECODE = 'A001' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'A001'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'A001'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'A001'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'A001'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'A001'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'A001'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'A001'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'A001'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'A001'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'A001'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'A001'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'A001'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'A001'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'A001'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'A001'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'A001'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'A001'
                     THEN VW17.STATVALUESHORTDESC
                END AS ESTATECODE ,
                CASE WHEN VW.STATTYPECODE = 'A002' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'A002'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'A002'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'A002'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'A002'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'A002'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'A002'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'A002'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'A002'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'A002'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'A002'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'A002'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'A002'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'A002'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'A002'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'A002'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'A002'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'A002'
                     THEN VW17.STATVALUESHORTDESC
                END AS AGEOFBLDG ,
                CASE WHEN VW.STATTYPECODE = 'A003' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'A003'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'A003'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'A003'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'A003'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'A003'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'A003'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'A003'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'A003'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'A003'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'A003'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'A003'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'A003'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'A003'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'A003'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'A003'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'A003'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'A003'
                     THEN VW17.STATVALUESHORTDESC
                END AS ANNRENTALAMT ,
                CASE WHEN VW.STATTYPECODE = 'AE01' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'AE01'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'AE01'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'AE01'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'AE01'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'AE01'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'AE01'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'AE01'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'AE01'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'AE01'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'AE01'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'AE01'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'AE01'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'AE01'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'AE01'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'AE01'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'AE01'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'AE01'
                     THEN VW17.STATVALUESHORTDESC
                END AS CLAIMSECTION ,
                CASE WHEN VW.STATTYPECODE = 'C001' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'C001'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'C001'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'C001'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'C001'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'C001'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'C001'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'C001'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'C001'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'C001'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'C001'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'C001'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'C001'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'C001'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'C001'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'C001'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'C001'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'C001'
                     THEN VW17.STATVALUESHORTDESC
                END AS LARGECLAIM ,
                CASE WHEN VW.STATTYPECODE = 'C002' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'C002'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'C002'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'C002'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'C002'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'C002'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'C002'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'C002'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'C002'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'C002'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'C002'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'C002'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'C002'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'C002'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'C002'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'C002'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'C002'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'C002'
                     THEN VW17.STATVALUESHORTDESC
                END AS CATASTROPHE ,
                CASE WHEN VW.STATTYPECODE = 'C003' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'C003'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'C003'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'C003'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'C003'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'C003'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'C003'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'C003'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'C003'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'C003'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'C003'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'C003'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'C003'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'C003'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'C003'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'C003'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'C003'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'C003'
                     THEN VW17.STATVALUESHORTDESC
                END AS EXGRATIAPAYMENT ,
                CASE WHEN VW.STATTYPECODE = 'C004' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'C004'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'C004'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'C004'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'C004'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'C004'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'C004'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'C004'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'C004'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'C004'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'C004'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'C004'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'C004'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'C004'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'C004'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'C004'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'C004'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'C004'
                     THEN VW17.STATVALUESHORTDESC
                END AS DRIVERSAGEHK ,
                CASE WHEN VW.STATTYPECODE = 'C005' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'C005'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'C005'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'C005'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'C005'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'C005'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'C005'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'C005'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'C005'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'C005'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'C005'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'C005'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'C005'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'C005'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'C005'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'C005'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'C005'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'C005'
                     THEN VW17.STATVALUESHORTDESC
                END AS DRIVERSEXPERIENCE ,
                CASE WHEN VW.STATTYPECODE = 'C006' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'C006'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'C006'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'C006'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'C006'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'C006'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'C006'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'C006'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'C006'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'C006'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'C006'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'C006'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'C006'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'C006'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'C006'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'C006'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'C006'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'C006'
                     THEN VW17.STATVALUESHORTDESC
                END AS CLAIMDECLINE ,
                CASE WHEN VW.STATTYPECODE = 'C008' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'C008'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'C008'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'C008'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'C008'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'C008'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'C008'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'C008'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'C008'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'C008'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'C008'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'C008'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'C008'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'C008'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'C008'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'C008'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'C008'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'C008'
                     THEN VW17.STATVALUESHORTDESC
                END AS FRAUDCLAIM ,
                CASE WHEN VW.STATTYPECODE = 'C009' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'C009'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'C009'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'C009'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'C009'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'C009'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'C009'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'C009'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'C009'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'C009'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'C009'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'C009'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'C009'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'C009'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'C009'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'C009'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'C009'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'C009'
                     THEN VW17.STATVALUESHORTDESC
                END AS AGENTSINVOLVED ,
                CASE WHEN VW.STATTYPECODE = 'C010' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'C010'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'C010'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'C010'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'C010'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'C010'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'C010'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'C010'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'C010'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'C010'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'C010'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'C010'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'C010'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'C010'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'C010'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'C010'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'C010'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'C010'
                     THEN VW17.STATVALUESHORTDESC
                END AS TYPEOFACCIDENT ,
                CASE WHEN VW.STATTYPECODE = 'C011' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'C011'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'C011'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'C011'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'C011'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'C011'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'C011'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'C011'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'C011'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'C011'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'C011'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'C011'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'C011'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'C011'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'C011'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'C011'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'C011'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'C011'
                     THEN VW17.STATVALUESHORTDESC
                END AS ACCIDENTLOCATION ,
                CASE WHEN VW.STATTYPECODE = 'C012' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'C012'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'C012'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'C012'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'C012'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'C012'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'C012'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'C012'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'C012'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'C012'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'C012'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'C012'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'C012'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'C012'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'C012'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'C012'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'C012'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'C012'
                     THEN VW17.STATVALUESHORTDESC
                END AS LEGALCASE ,
                CASE WHEN VW.STATTYPECODE = 'C013' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'C013'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'C013'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'C013'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'C013'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'C013'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'C013'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'C013'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'C013'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'C013'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'C013'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'C013'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'C013'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'C013'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'C013'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'C013'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'C013'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'C013'
                     THEN VW17.STATVALUESHORTDESC
                END AS RECOVERYCASE ,
                CASE WHEN VW.STATTYPECODE = 'C014' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'C014'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'C014'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'C014'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'C014'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'C014'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'C014'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'C014'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'C014'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'C014'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'C014'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'C014'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'C014'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'C014'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'C014'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'C014'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'C014'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'C014'
                     THEN VW17.STATVALUESHORTDESC
                END AS MOTORCAUSE ,
                CASE WHEN VW.STATTYPECODE = 'C015' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'C015'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'C015'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'C015'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'C015'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'C015'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'C015'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'C015'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'C015'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'C015'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'C015'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'C015'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'C015'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'C015'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'C015'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'C015'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'C015'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'C015'
                     THEN VW17.STATVALUESHORTDESC
                END AS MEDIATIONCASE ,
                CASE WHEN VW.STATTYPECODE = 'C016' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'C016'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'C016'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'C016'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'C016'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'C016'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'C016'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'C016'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'C016'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'C016'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'C016'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'C016'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'C016'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'C016'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'C016'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'C016'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'C016'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'C016'
                     THEN VW17.STATVALUESHORTDESC
                END AS PSYCHIATRICIMPAIRMT ,
                CASE WHEN VW.STATTYPECODE = 'C017' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'C017'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'C017'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'C017'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'C017'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'C017'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'C017'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'C017'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'C017'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'C017'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'C017'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'C017'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'C017'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'C017'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'C017'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'C017'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'C017'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'C017'
                     THEN VW17.STATVALUESHORTDESC
                END AS SPECIALEVENT ,
                CASE WHEN VW.STATTYPECODE = 'CC01' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'CC01'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'CC01'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'CC01'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'CC01'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'CC01'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'CC01'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'CC01'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'CC01'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'CC01'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'CC01'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'CC01'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'CC01'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'CC01'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'CC01'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'CC01'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'CC01'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'CC01'
                     THEN VW17.STATVALUESHORTDESC
                END AS TYPEOFCOMMODITY ,
                CASE WHEN VW.STATTYPECODE = 'CC02' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'CC02'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'CC02'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'CC02'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'CC02'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'CC02'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'CC02'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'CC02'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'CC02'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'CC02'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'CC02'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'CC02'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'CC02'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'CC02'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'CC02'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'CC02'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'CC02'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'CC02'
                     THEN VW17.STATVALUESHORTDESC
                END AS PACKING ,
                CASE WHEN VW.STATTYPECODE = 'CC03' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'CC03'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'CC03'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'CC03'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'CC03'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'CC03'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'CC03'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'CC03'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'CC03'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'CC03'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'CC03'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'CC03'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'CC03'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'CC03'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'CC03'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'CC03'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'CC03'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'CC03'
                     THEN VW17.STATVALUESHORTDESC
                END AS METHODOFTRANSIT ,
                CASE WHEN VW.STATTYPECODE = 'CC04' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'CC04'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'CC04'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'CC04'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'CC04'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'CC04'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'CC04'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'CC04'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'CC04'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'CC04'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'CC04'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'CC04'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'CC04'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'CC04'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'CC04'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'CC04'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'CC04'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'CC04'
                     THEN VW17.STATVALUESHORTDESC
                END AS PORTOFLOADING ,
                CASE WHEN VW.STATTYPECODE = 'CC05' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'CC05'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'CC05'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'CC05'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'CC05'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'CC05'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'CC05'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'CC05'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'CC05'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'CC05'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'CC05'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'CC05'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'CC05'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'CC05'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'CC05'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'CC05'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'CC05'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'CC05'
                     THEN VW17.STATVALUESHORTDESC
                END AS PORTOFDISCHARGE ,
                CASE WHEN VW.STATTYPECODE = 'CC06' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'CC06'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'CC06'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'CC06'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'CC06'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'CC06'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'CC06'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'CC06'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'CC06'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'CC06'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'CC06'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'CC06'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'CC06'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'CC06'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'CC06'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'CC06'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'CC06'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'CC06'
                     THEN VW17.STATVALUESHORTDESC
                END AS INTERESTCATEGORY ,
                CASE WHEN VW.STATTYPECODE = 'CC07' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'CC07'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'CC07'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'CC07'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'CC07'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'CC07'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'CC07'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'CC07'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'CC07'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'CC07'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'CC07'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'CC07'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'CC07'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'CC07'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'CC07'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'CC07'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'CC07'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'CC07'
                     THEN VW17.STATVALUESHORTDESC
                END AS DECLARATION ,
                CASE WHEN VW.STATTYPECODE = 'CM01' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'CM01'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'CM01'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'CM01'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'CM01'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'CM01'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'CM01'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'CM01'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'CM01'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'CM01'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'CM01'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'CM01'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'CM01'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'CM01'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'CM01'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'CM01'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'CM01'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'CM01'
                     THEN VW17.STATVALUESHORTDESC
                END AS LOCALGMTTIMES ,
                CASE WHEN VW.STATTYPECODE = 'CM02' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'CM02'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'CM02'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'CM02'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'CM02'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'CM02'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'CM02'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'CM02'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'CM02'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'CM02'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'CM02'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'CM02'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'CM02'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'CM02'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'CM02'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'CM02'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'CM02'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'CM02'
                     THEN VW17.STATVALUESHORTDESC
                END AS NATUREOFHULL ,
                CASE WHEN VW.STATTYPECODE = 'CM03' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'CM03'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'CM03'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'CM03'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'CM03'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'CM03'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'CM03'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'CM03'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'CM03'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'CM03'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'CM03'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'CM03'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'CM03'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'CM03'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'CM03'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'CM03'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'CM03'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'CM03'
                     THEN VW17.STATVALUESHORTDESC
                END AS WARFLAG ,
                CASE WHEN VW.STATTYPECODE = 'DRVO' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'DRVO'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'DRVO'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'DRVO'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'DRVO'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'DRVO'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'DRVO'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'DRVO'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'DRVO'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'DRVO'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'DRVO'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'DRVO'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'DRVO'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'DRVO'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'DRVO'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'DRVO'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'DRVO'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'DRVO'
                     THEN VW17.STATVALUESHORTDESC
                END AS DRVIODATAEXTRACT ,
                CASE WHEN VW.STATTYPECODE = 'E001' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'E001'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'E001'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'E001'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'E001'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'E001'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'E001'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'E001'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'E001'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'E001'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'E001'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'E001'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'E001'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'E001'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'E001'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'E001'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'E001'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'E001'
                     THEN VW17.STATVALUESHORTDESC
                END AS WORKS ,
                CASE WHEN VW.STATTYPECODE = 'E002' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'E002'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'E002'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'E002'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'E002'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'E002'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'E002'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'E002'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'E002'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'E002'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'E002'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'E002'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'E002'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'E002'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'E002'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'E002'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'E002'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'E002'
                     THEN VW17.STATVALUESHORTDESC
                END AS NOOFTYPHOONSEASON ,
                CASE WHEN VW.STATTYPECODE = 'E003' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'E003'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'E003'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'E003'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'E003'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'E003'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'E003'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'E003'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'E003'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'E003'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'E003'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'E003'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'E003'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'E003'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'E003'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'E003'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'E003'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'E003'
                     THEN VW17.STATVALUESHORTDESC
                END AS INDUSTRIALGROUPINGS ,
                CASE WHEN VW.STATTYPECODE = 'E004' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'E004'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'E004'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'E004'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'E004'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'E004'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'E004'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'E004'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'E004'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'E004'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'E004'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'E004'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'E004'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'E004'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'E004'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'E004'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'E004'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'E004'
                     THEN VW17.STATVALUESHORTDESC
                END AS INCLBOILEREXPL ,
                CASE WHEN VW.STATTYPECODE = 'E005' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'E005'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'E005'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'E005'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'E005'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'E005'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'E005'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'E005'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'E005'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'E005'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'E005'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'E005'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'E005'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'E005'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'E005'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'E005'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'E005'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'E005'
                     THEN VW17.STATVALUESHORTDESC
                END AS FOLLOWEDBY ,
                CASE WHEN VW.STATTYPECODE = 'E006' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'E006'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'E006'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'E006'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'E006'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'E006'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'E006'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'E006'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'E006'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'E006'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'E006'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'E006'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'E006'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'E006'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'E006'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'E006'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'E006'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'E006'
                     THEN VW17.STATVALUESHORTDESC
                END AS COMPUTEREQUIPMENT ,
                CASE WHEN VW.STATTYPECODE = 'E007' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'E007'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'E007'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'E007'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'E007'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'E007'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'E007'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'E007'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'E007'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'E007'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'E007'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'E007'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'E007'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'E007'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'E007'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'E007'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'E007'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'E007'
                     THEN VW17.STATVALUESHORTDESC
                END AS MAINTANEOUSPERIOD ,
                CASE WHEN VW.STATTYPECODE = 'EEAP' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'EEAP'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'EEAP'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'EEAP'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'EEAP'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'EEAP'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'EEAP'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'EEAP'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'EEAP'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'EEAP'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'EEAP'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'EEAP'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'EEAP'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'EEAP'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'EEAP'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'EEAP'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'EEAP'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'EEAP'
                     THEN VW17.STATVALUESHORTDESC
                END AS ESTIMATEDANNUALPRM ,
                CASE WHEN VW.STATTYPECODE = 'EPAY' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'EPAY'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'EPAY'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'EPAY'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'EPAY'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'EPAY'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'EPAY'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'EPAY'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'EPAY'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'EPAY'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'EPAY'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'EPAY'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'EPAY'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'EPAY'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'EPAY'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'EPAY'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'EPAY'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'EPAY'
                     THEN VW17.STATVALUESHORTDESC
                END AS PAYMENTGATEWAY ,
                CASE WHEN VW.STATTYPECODE = 'EPOL' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'EPOL'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'EPOL'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'EPOL'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'EPOL'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'EPOL'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'EPOL'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'EPOL'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'EPOL'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'EPOL'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'EPOL'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'EPOL'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'EPOL'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'EPOL'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'EPOL'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'EPOL'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'EPOL'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'EPOL'
                     THEN VW17.STATVALUESHORTDESC
                END AS EPOLICY ,
                CASE WHEN VW.STATTYPECODE = 'F001' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'F001'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'F001'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'F001'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'F001'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'F001'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'F001'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'F001'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'F001'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'F001'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'F001'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'F001'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'F001'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'F001'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'F001'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'F001'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'F001'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'F001'
                     THEN VW17.STATVALUESHORTDESC
                END AS ADDITIONALPERILS ,
                CASE WHEN VW.STATTYPECODE = 'F003' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'F003'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'F003'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'F003'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'F003'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'F003'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'F003'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'F003'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'F003'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'F003'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'F003'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'F003'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'F003'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'F003'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'F003'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'F003'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'F003'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'F003'
                     THEN VW17.STATVALUESHORTDESC
                END AS SPRINKLER ,
                CASE WHEN VW.STATTYPECODE = 'F004' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'F004'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'F004'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'F004'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'F004'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'F004'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'F004'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'F004'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'F004'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'F004'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'F004'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'F004'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'F004'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'F004'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'F004'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'F004'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'F004'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'F004'
                     THEN VW17.STATVALUESHORTDESC
                END AS REMOTESITE ,
                CASE WHEN VW.STATTYPECODE = 'F005' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'F005'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'F005'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'F005'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'F005'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'F005'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'F005'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'F005'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'F005'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'F005'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'F005'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'F005'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'F005'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'F005'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'F005'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'F005'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'F005'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'F005'
                     THEN VW17.STATVALUESHORTDESC
                END AS FLOORINDICATOR ,
                CASE WHEN VW.STATTYPECODE = 'F007' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'F007'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'F007'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'F007'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'F007'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'F007'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'F007'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'F007'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'F007'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'F007'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'F007'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'F007'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'F007'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'F007'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'F007'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'F007'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'F007'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'F007'
                     THEN VW17.STATVALUESHORTDESC
                END AS BUSINESSSECTORS ,
                CASE WHEN VW.STATTYPECODE = 'IEEV' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'IEEV'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'IEEV'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'IEEV'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'IEEV'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'IEEV'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'IEEV'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'IEEV'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'IEEV'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'IEEV'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'IEEV'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'IEEV'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'IEEV'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'IEEV'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'IEEV'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'IEEV'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'IEEV'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'IEEV'
                     THEN VW17.STATVALUESHORTDESC
                END AS EVENTTYPE ,
                CASE WHEN VW.STATTYPECODE = 'L001' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'L001'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'L001'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'L001'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'L001'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'L001'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'L001'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'L001'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'L001'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'L001'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'L001'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'L001'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'L001'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'L001'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'L001'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'L001'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'L001'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'L001'
                     THEN VW17.STATVALUESHORTDESC
                END AS TERRITORYLIMIT ,
                CASE WHEN VW.STATTYPECODE = 'L002' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'L002'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'L002'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'L002'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'L002'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'L002'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'L002'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'L002'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'L002'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'L002'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'L002'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'L002'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'L002'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'L002'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'L002'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'L002'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'L002'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'L002'
                     THEN VW17.STATVALUESHORTDESC
                END AS HAZARDGROUP ,
                CASE WHEN VW.STATTYPECODE = 'MLGD' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'MLGD'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'MLGD'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'MLGD'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'MLGD'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'MLGD'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'MLGD'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'MLGD'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'MLGD'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'MLGD'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'MLGD'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'MLGD'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'MLGD'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'MLGD'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'MLGD'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'MLGD'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'MLGD'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'MLGD'
                     THEN VW17.STATVALUESHORTDESC
                END AS MANUTRAVELGROUPDIS ,
                CASE WHEN VW.STATTYPECODE = 'NCDT' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'NCDT'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'NCDT'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'NCDT'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'NCDT'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'NCDT'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'NCDT'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'NCDT'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'NCDT'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'NCDT'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'NCDT'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'NCDT'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'NCDT'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'NCDT'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'NCDT'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'NCDT'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'NCDT'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'NCDT'
                     THEN VW17.STATVALUESHORTDESC
                END AS NCDTYPE ,
                CASE WHEN VW.STATTYPECODE = 'OWTL' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'OWTL'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'OWTL'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'OWTL'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'OWTL'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'OWTL'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'OWTL'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'OWTL'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'OWTL'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'OWTL'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'OWTL'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'OWTL'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'OWTL'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'OWTL'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'OWTL'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'OWTL'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'OWTL'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'OWTL'
                     THEN VW17.STATVALUESHORTDESC
                END AS ONEWAYTRAVEL ,
                CASE WHEN VW.STATTYPECODE = 'PWER' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'PWER'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'PWER'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'PWER'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'PWER'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'PWER'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'PWER'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'PWER'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'PWER'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'PWER'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'PWER'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'PWER'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'PWER'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'PWER'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'PWER'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'PWER'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'PWER'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'PWER'
                     THEN VW17.STATVALUESHORTDESC
                END AS POWERNONPOWER ,
                CASE WHEN VW.STATTYPECODE = 'R/N' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'R/N' THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'R/N' THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'R/N' THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'R/N' THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'R/N' THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'R/N' THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'R/N' THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'R/N' THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'R/N' THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'R/N'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'R/N'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'R/N'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'R/N'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'R/N'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'R/N'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'R/N'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'R/N'
                     THEN VW17.STATVALUESHORTDESC
                END AS RENEWALNEWBUSINESS ,
                CASE WHEN VW.STATTYPECODE = 'REAS' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'REAS'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'REAS'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'REAS'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'REAS'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'REAS'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'REAS'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'REAS'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'REAS'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'REAS'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'REAS'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'REAS'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'REAS'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'REAS'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'REAS'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'REAS'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'REAS'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'REAS'
                     THEN VW17.STATVALUESHORTDESC
                END AS REASONOFCANCEL ,
                CASE WHEN VW.STATTYPECODE = 'REAT' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'REAT'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'REAT'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'REAT'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'REAT'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'REAT'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'REAT'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'REAT'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'REAT'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'REAT'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'REAT'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'REAT'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'REAT'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'REAT'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'REAT'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'REAT'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'REAT'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'REAT'
                     THEN VW17.STATVALUESHORTDESC
                END AS REASONFORTHISTX ,
                CASE WHEN VW.STATTYPECODE = 'RNRF' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'RNRF'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'RNRF'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'RNRF'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'RNRF'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'RNRF'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'RNRF'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'RNRF'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'RNRF'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'RNRF'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'RNRF'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'RNRF'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'RNRF'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'RNRF'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'RNRF'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'RNRF'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'RNRF'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'RNRF'
                     THEN VW17.STATVALUESHORTDESC
                END AS REVIEWREFERHK ,
                CASE WHEN VW.STATTYPECODE = 'RNWB' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'RNWB'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'RNWB'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'RNWB'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'RNWB'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'RNWB'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'RNWB'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'RNWB'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'RNWB'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'RNWB'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'RNWB'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'RNWB'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'RNWB'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'RNWB'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'RNWB'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'RNWB'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'RNWB'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'RNWB'
                     THEN VW17.STATVALUESHORTDESC
                END AS RENEWABLESBIZ ,
                CASE WHEN VW.STATTYPECODE = 'S001' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'S001'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'S001'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'S001'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'S001'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'S001'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'S001'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'S001'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'S001'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'S001'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'S001'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'S001'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'S001'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'S001'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'S001'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'S001'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'S001'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'S001'
                     THEN VW17.STATVALUESHORTDESC
                END AS PROFESSIONS ,
                CASE WHEN VW.STATTYPECODE = 'S002' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'S002'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'S002'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'S002'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'S002'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'S002'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'S002'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'S002'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'S002'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'S002'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'S002'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'S002'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'S002'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'S002'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'S002'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'S002'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'S002'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'S002'
                     THEN VW17.STATVALUESHORTDESC
                END AS TENANTSOCCUPATION ,
                CASE WHEN VW.STATTYPECODE = 'TOOP' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'TOOP'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'TOOP'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'TOOP'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'TOOP'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'TOOP'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'TOOP'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'TOOP'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'TOOP'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'TOOP'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'TOOP'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'TOOP'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'TOOP'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'TOOP'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'TOOP'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'TOOP'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'TOOP'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'TOOP'
                     THEN VW17.STATVALUESHORTDESC
                END AS TYPEOFONLINEPOL ,
                CASE WHEN VW.STATTYPECODE = 'U001' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'U001'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'U001'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'U001'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'U001'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'U001'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'U001'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'U001'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'U001'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'U001'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'U001'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'U001'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'U001'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'U001'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'U001'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'U001'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'U001'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'U001'
                     THEN VW17.STATVALUESHORTDESC
                END AS OCCUPATIONCODE ,
                CASE WHEN VW.STATTYPECODE = 'U002' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'U002'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'U002'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'U002'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'U002'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'U002'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'U002'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'U002'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'U002'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'U002'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'U002'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'U002'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'U002'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'U002'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'U002'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'U002'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'U002'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'U002'
                     THEN VW17.STATVALUESHORTDESC
                END AS MOTOROCCUPATIONCOD ,
                CASE WHEN VW.STATTYPECODE = 'U003' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'U003'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'U003'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'U003'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'U003'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'U003'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'U003'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'U003'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'U003'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'U003'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'U003'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'U003'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'U003'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'U003'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'U003'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'U003'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'U003'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'U003'
                     THEN VW17.STATVALUESHORTDESC
                END AS AHOCCUPATIONCODE ,
                CASE WHEN VW.STATTYPECODE = 'V001' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'V001'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'V001'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'V001'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'V001'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'V001'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'V001'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'V001'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'V001'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'V001'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'V001'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'V001'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'V001'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'V001'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'V001'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'V001'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'V001'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'V001'
                     THEN VW17.STATVALUESHORTDESC
                END AS ALARMTYPE ,
                CASE WHEN VW.STATTYPECODE = 'VSTA' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'VSTA'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'VSTA'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'VSTA'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'VSTA'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'VSTA'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'VSTA'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'VSTA'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'VSTA'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'VSTA'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'VSTA'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'VSTA'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'VSTA'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'VSTA'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'VSTA'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'VSTA'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'VSTA'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'VSTA'
                     THEN VW17.STATVALUESHORTDESC
                END AS VEHICLESTATUS ,
                CASE WHEN VW.STATTYPECODE = 'W001' THEN VW.STATVALUESHORTDESC
                     WHEN VW1.STATTYPECODE = 'W001'
                     THEN VW1.STATVALUESHORTDESC
                     WHEN VW2.STATTYPECODE = 'W001'
                     THEN VW2.STATVALUESHORTDESC
                     WHEN VW3.STATTYPECODE = 'W001'
                     THEN VW3.STATVALUESHORTDESC
                     WHEN VW4.STATTYPECODE = 'W001'
                     THEN VW4.STATVALUESHORTDESC
                     WHEN VW5.STATTYPECODE = 'W001'
                     THEN VW5.STATVALUESHORTDESC
                     WHEN VW6.STATTYPECODE = 'W001'
                     THEN VW6.STATVALUESHORTDESC
                     WHEN VW7.STATTYPECODE = 'W001'
                     THEN VW7.STATVALUESHORTDESC
                     WHEN VW8.STATTYPECODE = 'W001'
                     THEN VW8.STATVALUESHORTDESC
                     WHEN VW9.STATTYPECODE = 'W001'
                     THEN VW9.STATVALUESHORTDESC
                     WHEN VW10.STATTYPECODE = 'W001'
                     THEN VW10.STATVALUESHORTDESC
                     WHEN VW11.STATTYPECODE = 'W001'
                     THEN VW11.STATVALUESHORTDESC
                     WHEN VW12.STATTYPECODE = 'W001'
                     THEN VW12.STATVALUESHORTDESC
                     WHEN VW13.STATTYPECODE = 'W001'
                     THEN VW13.STATVALUESHORTDESC
                     WHEN VW14.STATTYPECODE = 'W001'
                     THEN VW14.STATVALUESHORTDESC
                     WHEN VW15.STATTYPECODE = 'W001'
                     THEN VW15.STATVALUESHORTDESC
                     WHEN VW16.STATTYPECODE = 'W001'
                     THEN VW16.STATVALUESHORTDESC
                     WHEN VW17.STATTYPECODE = 'W001'
                     THEN VW17.STATVALUESHORTDESC
                END AS ECCLASSIFICATION ,
                T.UnderwritingYear ,
                T.OpenCoverMasterPolicy ,
                T.CoverExpiryDate ,
                T.TimeofLoss ,
                T.EntryTime ,
                T.Reciprocal ,
                T.CedingCompanyCessionNumber ,
                T.CedingCompanyClaim ,
                T.Coinsurance ,
                T.BillCoinsurerShare ,
                T.CoinsurancePercentage ,
                T.ICNo ,
                T.OldICNo ,
                T.Vehicle_Vessel ,
                T.VesselNo ,
				@source_key
        FROM    #TEMP T
                LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW ON SUBSTRING(T.STATTYPECODE,
                                                              1, 4) = VW.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              1, 4) = VW.STATVALUECODE
                LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW1 ON SUBSTRING(T.STATTYPECODE,
                                                              5, 4) = VW1.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              5, 4) = VW1.STATVALUECODE
                LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW2 ON SUBSTRING(T.STATTYPECODE,
                                                              9, 4) = VW2.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              9, 4) = VW2.STATVALUECODE
                LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW3 ON SUBSTRING(T.STATTYPECODE,
                                                              13, 4) = VW3.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              13, 4) = VW3.STATVALUECODE
                LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW4 ON SUBSTRING(T.STATTYPECODE,
                                                              17, 4) = VW4.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              17, 4) = VW4.STATVALUECODE
                LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW5 ON SUBSTRING(T.STATTYPECODE,
                                                              21, 4) = VW5.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              21, 4) = VW5.STATVALUECODE
                LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW6 ON SUBSTRING(T.STATTYPECODE,
                                                              25, 4) = VW6.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              25, 4) = VW6.STATVALUECODE
                LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW7 ON SUBSTRING(T.STATTYPECODE,
                                                              29, 4) = VW7.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              29, 4) = VW7.STATVALUECODE
                LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW8 ON SUBSTRING(T.STATTYPECODE,
                                                              33, 4) = VW8.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              33, 4) = VW8.STATVALUECODE
                LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW9 ON SUBSTRING(T.STATTYPECODE,
                                                              37, 4) = VW9.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              37, 4) = VW9.STATVALUECODE
                LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW10 ON SUBSTRING(T.STATTYPECODE,
                                                              41, 4) = VW10.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              41, 4) = VW10.STATVALUECODE
                LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW11 ON SUBSTRING(T.STATTYPECODE,
                                                              45, 4) = VW11.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              45, 4) = VW11.STATVALUECODE
                LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW12 ON SUBSTRING(T.STATTYPECODE,
                                                              49, 4) = VW12.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              49, 4) = VW12.STATVALUECODE
                LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW13 ON SUBSTRING(T.STATTYPECODE,
                                                              53, 4) = VW13.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              53, 4) = VW13.STATVALUECODE
                LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW14 ON SUBSTRING(T.STATTYPECODE,
                                                              57, 4) = VW14.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              57, 4) = VW14.STATVALUECODE
                LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW15 ON SUBSTRING(T.STATTYPECODE,
                                                              61, 4) = VW15.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              61, 4) = VW15.STATVALUECODE
                LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW16 ON SUBSTRING(T.STATTYPECODE,
                                                              65, 4) = VW16.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              65, 4) = VW16.STATVALUECODE
                LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW17 ON SUBSTRING(T.STATTYPECODE,
                                                              69, 4) = VW17.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              69, 4) = VW17.STATVALUECODE;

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
