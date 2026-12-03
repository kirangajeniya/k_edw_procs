-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_additional_claim_fields_SG


CREATE PROCEDURE dbo.usp_load_additional_claim_fields_SG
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
                A.VesselNo ,
                A.Age ,
                A.Nationality ,
                A.Designation ,
                A.Entity ,
                A.Zone ,
                A.AccidentPlace ,
                A.InjuryType ,
                A.InjuryCause ,
                A.HCMAppointed ,
                A.Hospitalised ,
                A.EmployeeNo ,
                A.MOMreportingDate
        INTO    #TEMP
        FROM    ( SELECT DISTINCT
                            CASE WHEN CLM120.loss = ' '
                                 THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(CLM100.claim)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.clmant)))
                                      + '-' + 'X' + '-' + 'X'
                                 WHEN CLM120.loss2 = ' '
                                 THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(CLM100.claim)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.clmant)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.loss)))
                                      + '-' + 'X'
                                 ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(CLM100.claim)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.clmant)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.loss)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.loss2)))
                            END AS CLM_CD ,
                            CASE WHEN CLM100.loss1 = ' ' THEN '-9999'
                                 ELSE CLM100.loss1 + CLM100.loss2
                                      + CLM100.loss3
                            END AS CLM_NAME ,
                            CLM100.claim AS CLM_MST_REF ,
                            CLM100.policy + '_'
                            + CAST(CLM100.rencnt AS VARCHAR(2)) AS MSTR_PLCY_CD ,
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
                            CLM100.vesno AS VesselNo ,
                            IH.age AS Age ,
                            IH.nation AS Nationality ,
                            IH.design AS Designation ,
                            IH.entity AS Entity ,
                            IH.zone AS Zone ,
                            IH.pl_acc AS AccidentPlace ,
                            IH.injury_t AS InjuryType ,
                            IH.injury_c AS InjuryCause ,
                            IH.hcm AS HCMAppointed ,
                            IH.hosp AS Hospitalised ,
                            IH.empno AS EmployeeNo ,
                            IH.momdat AS MOMreportingDate
                  FROM      AW_SRC.premium_singapore.clm100 CLM100
                            JOIN AW_SRC.premium_singapore.Clm120 CLM120 ON CLM100.claim = CLM120.claim
                            LEFT JOIN ( SELECT  *
                                        FROM    AW_SRC.premium_singapore.ihm132
                                        WHERE   clmant = 1
                                      ) IH ON CLM100.claim = IH.claim
                  WHERE     1 = 1
                            AND CLM100.branch = 'SB'
                ) A;
 
         INSERT  INTO dbo.additional_claim_fields
                ( CLM_CD ,
                  CLM_NAME ,
                  MSTR_PLCY_CD ,
                  BOUNCEBACKCODE ,
                  CAMPAIGNCODE ,
                  CONSTRUCTION ,
                  DROPNO ,
                  ESTMAXLOSS ,
                  GIASUBCLASS ,
                  HAZARDLEVEL ,
                  NOOFPERSONINSURED ,
                  MAKEMODEL ,
                  NEXTSURVEY ,
                  OCCUPATION ,
                  PREMIUMPAYMENTTYPE ,
                  PROFESSION ,
                  RISKCLASSIFICATION ,
                  SUPPCUSTINDPN ,
                  SURVEYDONE ,
                  DRIVERPOLICYHOLDER ,
                  CAUSEOFLOSS ,
                  COUNTRYOFLOSS ,
                  TIMEBARMONTH ,
                  TIMEBARYEAR ,
                  DRIVERSAGE ,
                  INSURANCESCHEME ,
                  TRAVELREGION ,
                  TYPEOFCOVER ,
                  [PLAN] ,
                  YEWLIANSPARKSCHM ,
                  CRESTAZONE ,
                  BUSINESSTYPE ,
                  CLASSIFICATION ,
                  INCLUDINGUSACAN ,
                  CORPORATEGROUP ,
                  ARISINGFROMTTFW ,
                  SMELRiskRFlowPLD ,
                  CommercialPersonal ,
                  GIRO ,
                  WINBACK ,
                  TYPEOFCARGOCAT ,
                  TYPEOFSHIPMENT ,
                  EXTENSIONRISKS ,
                  CARGOUWCATEGORIES ,
                  TRADEOCCUPCODE ,
                  TRADECODE ,
                  HAZARDLEVELL ,
                  PAYMENTFRAMEWORK ,
                  CITIBANKEXCEPTIONS ,
                  PARALLELIMPORTCAR ,
                  ONESTOPCARGOFREIGHT ,
                  CARGONEWRENEWAL ,
                  RIARRANGEMENT ,
                  CUSTOMERSUPPLIEREX ,
                  CATEGORY ,
                  NATURALCATASTROPHE ,
                  REPORTINGCENTRE ,
                  REPORTINGONLY ,
                  REVIEWREFER ,
                  HULLBUSINESSCLASS ,
                  CANCELLATIONREASON ,
                  TYPEOFCARGO ,
                  NEARATING ,
                  PORTFOLIOTRANSFER ,
                  OCCUPIEDBYHOWNER ,
                  RENEWABLESOTHER ,
                  ASSUREDSLOCATION ,
                  LEADERFOLLOWER ,
                  PACKAGETYPE ,
                  LOSSCODE ,
                  PROFITCENTERPKG ,
                  UnderwritingYear ,
                  OpenCoverMasterPolicy ,
                  CoverExpiryDate ,
                  TimeofLoss ,
                  EntryTime ,
                  Reciprocal ,
                  CedingCompanyCessionNumber ,
                  CedingCompanyClaim ,
                  Coinsurance ,
                  BillCoinsurerShare ,
                  CoinsurancePercentage ,
                  ICNo ,
                  OldICNo ,
                  Vehicle_Vessel ,
                  VesselNo ,
                  AGE ,
                  NATIONALITY ,
                  DESIGNATION ,
                  ENTITY ,
                  ZONE ,
                  ACCIDENTPLACE ,
                  INJURYTYPE ,
                  INJURYCAUSE ,
                  HCMAPPOINTED ,
                  HOSPITALISED ,
                  EMPLOYEENO ,
                  MOMREPORTINGDATE ,
                  SOURCE_KEY
                )
                SELECT  T.CLM_CD ,
                        T.CLM_NAME ,
                        T.MSTR_PLCY_CD ,
                        CASE WHEN VW.StatTypeCode = 001
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 001
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 001
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 001
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 001
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 001
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 001
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 001
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 001
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 001
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 001
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 001
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 001
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 001
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 001
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 001
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 001
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 001
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 001
                             THEN VW18.StatValueShortDesc
                        END AS BOUNCEBACKCODE ,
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
                             WHEN VW12.StatTypeCode = 002
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 002
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 002
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 002
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 002
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 002
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 002
                             THEN VW18.StatValueShortDesc
                        END AS CAMPAIGNCODE ,
                        CASE WHEN VW.StatTypeCode = 003
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 003
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 003
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 003
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 003
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 003
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 003
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 003
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 003
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 003
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 003
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 003
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 003
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 003
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 003
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 003
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 003
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 003
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 003
                             THEN VW18.StatValueShortDesc
                        END AS CONSTRUCTION ,
                        CASE WHEN VW.StatTypeCode = 004
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 004
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 004
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 004
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 004
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 004
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 004
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 004
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 004
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 004
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 004
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 004
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 004
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 004
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 004
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 004
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 004
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 004
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 004
                             THEN VW18.StatValueShortDesc
                        END AS DROPNO ,
                        CASE WHEN VW.StatTypeCode = 005
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 005
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 005
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 005
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 005
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 005
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 005
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 005
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 005
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 005
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 005
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 005
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 005
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 005
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 005
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 005
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 005
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 005
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 005
                             THEN VW18.StatValueShortDesc
                        END AS ESTMAXLOSS ,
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
                             WHEN VW12.StatTypeCode = 006
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 006
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 006
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 006
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 006
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 006
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 006
                             THEN VW18.StatValueShortDesc
                        END AS GIASUBCLASS ,
                        CASE WHEN VW.StatTypeCode = 007
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 007
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 007
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 007
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 007
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 007
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 007
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 007
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 007
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 007
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 007
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 007
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 007
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 007
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 007
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 007
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 007
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 007
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 007
                             THEN VW18.StatValueShortDesc
                        END AS HAZARDLEVEL ,
                        CASE WHEN VW.StatTypeCode = 008
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 008
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 008
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 008
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 008
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 008
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 008
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 008
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 008
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 008
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 008
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 008
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 008
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 008
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 008
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 008
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 008
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 008
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 008
                             THEN VW18.StatValueShortDesc
                        END AS NOOFPERSONINSURED ,
                        CASE WHEN VW.StatTypeCode = 009
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 009
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 009
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 009
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 009
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 009
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 009
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 009
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 009
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 009
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 009
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 009
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 009
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 009
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 009
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 009
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 009
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 009
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 009
                             THEN VW18.StatValueShortDesc
                        END AS MAKEMODEL ,
                        CASE WHEN VW.StatTypeCode = 010
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 010
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 010
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 010
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 010
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 010
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 010
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 010
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 010
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 010
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 010
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 010
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 010
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 010
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 010
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 010
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 010
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 010
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 010
                             THEN VW18.StatValueShortDesc
                        END AS NEXTSURVEY ,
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
                             WHEN VW12.StatTypeCode = 011
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 011
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 011
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 011
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 011
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 011
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 011
                             THEN VW18.StatValueShortDesc
                        END AS OCCUPATION ,
                        CASE WHEN VW.StatTypeCode = 012
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 012
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 012
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 012
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 012
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 012
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 012
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 012
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 012
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 012
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 012
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 012
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 012
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 012
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 012
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 012
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 012
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 012
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 012
                             THEN VW18.StatValueShortDesc
                        END AS PREMIUMPAYMENTTYPE ,
                        CASE WHEN VW.StatTypeCode = 013
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 013
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 013
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 013
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 013
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 013
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 013
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 013
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 013
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 013
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 013
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 013
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 013
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 013
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 013
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 013
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 013
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 013
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 013
                             THEN VW18.StatValueShortDesc
                        END AS PROFESSION ,
                        CASE WHEN VW.StatTypeCode = 014
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 014
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 014
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 014
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 014
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 014
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 014
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 014
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 014
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 014
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 014
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 014
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 014
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 014
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 014
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 014
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 014
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 014
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 014
                             THEN VW18.StatValueShortDesc
                        END AS RISKCLASSIFICATION ,
                        CASE WHEN VW.StatTypeCode = 015
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 015
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 015
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 015
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 015
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 015
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 015
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 015
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 015
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 015
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 015
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 015
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 015
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 015
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 015
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 015
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 015
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 015
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 015
                             THEN VW18.StatValueShortDesc
                        END AS SUPPCUSTINDPN ,
                        CASE WHEN VW.StatTypeCode = 016
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 016
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 016
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 016
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 016
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 016
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 016
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 016
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 016
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 016
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 016
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 016
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 016
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 016
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 016
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 016
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 016
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 016
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 016
                             THEN VW18.StatValueShortDesc
                        END AS SURVEYDONE ,
                        CASE WHEN VW.StatTypeCode = 018
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 018
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 018
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 018
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 018
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 018
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 018
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 018
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 018
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 018
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 018
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 018
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 018
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 018
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 018
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 018
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 018
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 018
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 018
                             THEN VW18.StatValueShortDesc
                        END AS DRIVERPOLICYHOLDER ,
                        CASE WHEN VW.StatTypeCode = 019
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 019
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 019
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 019
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 019
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 019
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 019
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 019
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 019
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 019
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 019
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 019
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 019
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 019
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 019
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 019
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 019
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 019
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 019
                             THEN VW18.StatValueShortDesc
                        END AS CAUSEOFLOSS ,
                        CASE WHEN VW.StatTypeCode = 020
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 020
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 020
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 020
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 020
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 020
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 020
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 020
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 020
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 020
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 020
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 020
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 020
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 020
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 020
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 020
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 020
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 020
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 020
                             THEN VW18.StatValueShortDesc
                        END AS COUNTRYOFLOSS ,
                        CASE WHEN VW.StatTypeCode = 022
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 022
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 022
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 022
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 022
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 022
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 022
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 022
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 022
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 022
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 022
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 022
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 022
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 022
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 022
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 022
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 022
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 022
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 022
                             THEN VW18.StatValueShortDesc
                        END AS TIMEBARMONTH ,
                        CASE WHEN VW.StatTypeCode = 023
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 023
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 023
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 023
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 023
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 023
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 023
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 023
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 023
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 023
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 023
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 023
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 023
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 023
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 023
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 023
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 023
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 023
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 023
                             THEN VW18.StatValueShortDesc
                        END AS TIMEBARYEAR ,
                        CASE WHEN VW.StatTypeCode = 024
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 024
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 024
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 024
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 024
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 024
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 024
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 024
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 024
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 024
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 024
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 024
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 024
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 024
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 024
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 024
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 024
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 024
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 024
                             THEN VW18.StatValueShortDesc
                        END AS DRIVERSAGE ,
                        CASE WHEN VW.StatTypeCode = 025
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 025
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 025
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 025
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 025
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 025
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 025
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 025
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 025
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 025
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 025
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 025
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 025
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 025
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 025
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 025
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 025
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 025
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 025
                             THEN VW18.StatValueShortDesc
                        END AS INSURANCESCHEME ,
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
                             WHEN VW12.StatTypeCode = 026
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 026
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 026
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 026
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 026
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 026
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 026
                             THEN VW18.StatValueShortDesc
                        END AS TRAVELREGION ,
                        CASE WHEN VW.StatTypeCode = 027
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 027
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 027
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 027
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 027
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 027
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 027
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 027
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 027
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 027
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 027
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 027
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 027
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 027
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 027
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 027
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 027
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 027
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 027
                             THEN VW18.StatValueShortDesc
                        END AS TYPEOFCOVER ,
                        CASE WHEN VW.StatTypeCode = 028
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 028
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 028
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 028
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 028
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 028
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 028
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 028
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 028
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 028
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 028
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 028
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 028
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 028
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 028
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 028
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 028
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 028
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 028
                             THEN VW18.StatValueShortDesc
                        END AS [PLAN] ,
                        CASE WHEN VW.StatTypeCode = 029
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 029
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 029
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 029
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 029
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 029
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 029
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 029
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 029
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 029
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 029
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 029
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 029
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 029
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 029
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 029
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 029
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 029
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 029
                             THEN VW18.StatValueShortDesc
                        END AS YEWLIANSPARKSCHM ,
                        CASE WHEN VW.StatTypeCode = 030
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 030
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 030
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 030
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 030
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 030
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 030
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 030
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 030
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 030
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 030
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 030
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 030
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 030
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 030
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 030
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 030
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 030
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 030
                             THEN VW18.StatValueShortDesc
                        END AS CRESTAZONE ,
                        CASE WHEN VW.StatTypeCode = 031
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 031
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 031
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 031
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 031
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 031
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 031
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 031
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 031
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 031
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 031
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 031
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 031
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 031
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 031
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 031
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 031
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 031
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 031
                             THEN VW18.StatValueShortDesc
                        END AS BUSINESSTYPE ,
                        CASE WHEN VW.StatTypeCode = 038
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 038
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 038
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 038
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 038
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 038
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 038
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 038
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 038
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 038
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 038
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 038
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 038
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 038
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 038
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 038
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 038
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 038
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 038
                             THEN VW18.StatValueShortDesc
                        END AS CLASSIFICATION ,
                        CASE WHEN VW.StatTypeCode = 040
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 040
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 040
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 040
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 040
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 040
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 040
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 040
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 040
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 040
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 040
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 040
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 040
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 040
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 040
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 040
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 040
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 040
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 040
                             THEN VW18.StatValueShortDesc
                        END AS INCLUDINGUSACAN ,
                        CASE WHEN VW.StatTypeCode = 041
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 041
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 041
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 041
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 041
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 041
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 041
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 041
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 041
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 041
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 041
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 041
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 041
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 041
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 041
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 041
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 041
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 041
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 041
                             THEN VW18.StatValueShortDesc
                        END AS CORPORATEGROUP ,
                        CASE WHEN VW.StatTypeCode = 042
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 042
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 042
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 042
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 042
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 042
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 042
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 042
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 042
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 042
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 042
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 042
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 042
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 042
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 042
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 042
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 042
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 042
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 042
                             THEN VW18.StatValueShortDesc
                        END AS ARISINGFROMTTFW ,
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
                             WHEN VW12.StatTypeCode = 043
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 043
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 043
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 043
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 043
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 043
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 043
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 044
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 044
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 044
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 044
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 044
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 044
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 044
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 045
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 045
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 045
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 045
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 045
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 045
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 045
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 046
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 046
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 046
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 046
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 046
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 046
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 046
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 047
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 047
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 047
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 047
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 047
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 047
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 047
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 048
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 048
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 048
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 048
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 048
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 048
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 048
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 049
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 049
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 049
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 049
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 049
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 049
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 049
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 050
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 050
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 050
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 050
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 050
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 050
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 050
                             THEN VW18.StatValueShortDesc
                        END AS CARGOUWCATEGORIES ,
                        CASE WHEN VW.StatTypeCode = 051
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 051
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 051
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 051
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 051
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 051
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 051
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 051
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 051
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 051
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 051
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 051
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 051
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 051
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 051
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 051
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 051
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 051
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 051
                             THEN VW18.StatValueShortDesc
                        END AS TRADEOCCUPCODE ,
                        CASE WHEN VW.StatTypeCode = 052
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 052
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 052
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 052
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 052
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 052
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 052
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 052
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 052
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 052
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 052
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 052
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 052
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 052
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 052
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 052
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 052
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 052
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 052
                             THEN VW18.StatValueShortDesc
                        END AS TRADECODE ,
                        CASE WHEN VW.StatTypeCode = 053
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 053
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 053
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 053
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 053
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 053
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 053
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 053
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 053
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 053
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 053
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 053
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 053
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 053
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 053
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 053
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 053
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 053
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 053
                             THEN VW18.StatValueShortDesc
                        END AS HAZARDLEVELL ,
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
                             WHEN VW12.StatTypeCode = 054
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 054
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 054
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 054
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 054
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 054
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 054
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 055
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 055
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 055
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 055
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 055
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 055
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 055
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 056
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 056
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 056
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 056
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 056
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 056
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 056
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 057
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 057
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 057
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 057
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 057
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 057
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 057
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 058
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 058
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 058
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 058
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 058
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 058
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 058
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 059
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 059
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 059
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 059
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 059
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 059
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 059
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 060
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 060
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 060
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 060
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 060
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 060
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 060
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 061
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 061
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 061
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 061
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 061
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 061
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 061
                             THEN VW18.StatValueShortDesc
                        END AS CATEGORY ,
                        CASE WHEN VW.StatTypeCode = 062
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 062
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 062
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 062
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 062
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 062
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 062
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 062
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 062
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 062
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 062
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 062
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 062
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 062
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 062
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 062
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 062
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 062
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 062
                             THEN VW18.StatValueShortDesc
                        END AS NATURALCATASTROPHE ,
                        CASE WHEN VW.StatTypeCode = 063
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 063
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 063
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 063
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 063
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 063
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 063
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 063
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 063
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 063
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 063
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 063
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 063
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 063
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 063
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 063
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 063
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 063
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 063
                             THEN VW18.StatValueShortDesc
                        END AS REPORTINGCENTRE ,
                        CASE WHEN VW.StatTypeCode = 064
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 064
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 064
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 064
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 064
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 064
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 064
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 064
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 064
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 064
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 064
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 064
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 064
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 064
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 064
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 064
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 064
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 064
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 064
                             THEN VW18.StatValueShortDesc
                        END AS REPORTINGONLY ,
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
                             WHEN VW12.StatTypeCode = 065
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 065
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 065
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 065
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 065
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 065
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 065
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 066
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 066
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 066
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 066
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 066
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 066
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 066
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 067
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 067
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 067
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 067
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 067
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 067
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 067
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 070
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 070
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 070
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 070
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 070
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 070
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 070
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 071
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 071
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 071
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 071
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 071
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 071
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 071
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 072
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 072
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 072
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 072
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 072
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 072
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 072
                             THEN VW18.StatValueShortDesc
                        END AS PORTFOLIOTRANSFER ,
                        CASE WHEN VW.StatTypeCode = 073
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 073
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 073
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 073
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 073
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 073
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 073
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 073
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 073
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 073
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 073
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 073
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 073
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 073
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 073
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 073
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 073
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 073
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 073
                             THEN VW18.StatValueShortDesc
                        END AS OCCUPIEDBYHOWNER ,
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
                             WHEN VW12.StatTypeCode = 074
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 074
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 074
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 074
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 074
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 074
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 074
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 075
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 075
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 075
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 075
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 075
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 075
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 075
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 076
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 076
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 076
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 076
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 076
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 076
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 076
                             THEN VW18.StatValueShortDesc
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
                             WHEN VW12.StatTypeCode = 077
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 077
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 077
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 077
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 077
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 077
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 077
                             THEN VW18.StatValueShortDesc
                        END AS PACKAGETYPE ,
                        CASE WHEN VW.StatTypeCode = 078
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 078
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 078
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 078
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 078
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 078
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 078
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 078
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 078
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 078
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 078
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 078
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 078
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 078
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 078
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 078
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 078
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 078
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 078
                             THEN VW18.StatValueShortDesc
                        END AS LOSSCODE ,
                        CASE WHEN VW.StatTypeCode = 079
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 079
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 079
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 079
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 079
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 079
                             THEN VW5.StatValueShortDesc
                             WHEN VW6.StatTypeCode = 079
                             THEN VW6.StatValueShortDesc
                             WHEN VW7.StatTypeCode = 079
                             THEN VW7.StatValueShortDesc
                             WHEN VW8.StatTypeCode = 079
                             THEN VW8.StatValueShortDesc
                             WHEN VW9.StatTypeCode = 079
                             THEN VW9.StatValueShortDesc
                             WHEN VW10.StatTypeCode = 079
                             THEN VW10.StatValueShortDesc
                             WHEN VW11.StatTypeCode = 079
                             THEN VW11.StatValueShortDesc
                             WHEN VW12.StatTypeCode = 079
                             THEN VW12.StatValueShortDesc
                             WHEN VW13.StatTypeCode = 079
                             THEN VW13.StatValueShortDesc
                             WHEN VW14.StatTypeCode = 079
                             THEN VW14.StatValueShortDesc
                             WHEN VW15.StatTypeCode = 079
                             THEN VW15.StatValueShortDesc
                             WHEN VW16.StatTypeCode = 079
                             THEN VW16.StatValueShortDesc
                             WHEN VW17.StatTypeCode = 079
                             THEN VW17.StatValueShortDesc
                             WHEN VW18.StatTypeCode = 079
                             THEN VW18.StatValueShortDesc
                        END AS PROFITCENTERPKG ,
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
                        T.AGE ,
                        T.NATIONALITY ,
                        T.DESIGNATION ,
                        T.ENTITY ,
                        T.ZONE ,
                        T.ACCIDENTPLACE ,
                        T.INJURYTYPE ,
                        T.INJURYCAUSE ,
                        T.HCMAPPOINTED ,
                        T.HOSPITALISED ,
                        T.EMPLOYEENO ,
                        T.MOMREPORTINGDATE ,
                        @source_key
                FROM    #TEMP T
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW ON SUBSTRING(T.STATTYPECODE,
                                                              1, 3) = VW.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              1, 4) = VW.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW1 ON SUBSTRING(T.STATTYPECODE,
                                                              5, 3) = VW1.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              5, 4) = VW1.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW2 ON SUBSTRING(T.STATTYPECODE,
                                                              9, 3) = VW2.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              9, 4) = VW2.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW3 ON SUBSTRING(T.STATTYPECODE,
                                                              13, 3) = VW3.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              13, 4) = VW3.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW4 ON SUBSTRING(T.STATTYPECODE,
                                                              17, 3) = VW4.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              17, 4) = VW4.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW5 ON SUBSTRING(T.STATTYPECODE,
                                                              21, 3) = VW5.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              21, 4) = VW5.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW6 ON SUBSTRING(T.STATTYPECODE,
                                                              25, 3) = VW6.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              25, 4) = VW6.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW7 ON SUBSTRING(T.STATTYPECODE,
                                                              29, 3) = VW7.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              29, 4) = VW7.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW8 ON SUBSTRING(T.STATTYPECODE,
                                                              33, 3) = VW8.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              33, 4) = VW8.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW9 ON SUBSTRING(T.STATTYPECODE,
                                                              37, 3) = VW9.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              37, 4) = VW9.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW10 ON SUBSTRING(T.STATTYPECODE,
                                                              41, 3) = VW10.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              41, 4) = VW10.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW11 ON SUBSTRING(T.STATTYPECODE,
                                                              45, 3) = VW11.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              45, 4) = VW11.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW12 ON SUBSTRING(T.STATTYPECODE,
                                                              49, 3) = VW12.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              49, 4) = VW12.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW13 ON SUBSTRING(T.STATTYPECODE,
                                                              53, 3) = VW13.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              53, 4) = VW13.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW14 ON SUBSTRING(T.STATTYPECODE,
                                                              57, 3) = VW14.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              57, 4) = VW14.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW15 ON SUBSTRING(T.STATTYPECODE,
                                                              61, 3) = VW15.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              61, 4) = VW15.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW16 ON SUBSTRING(T.STATTYPECODE,
                                                              65, 3) = VW16.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              65, 4) = VW16.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW17 ON SUBSTRING(T.STATTYPECODE,
                                                              69, 3) = VW17.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              69, 4) = VW17.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW18 ON SUBSTRING(T.STATTYPECODE,
                                                              73, 3) = VW18.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              73, 4) = VW18.StatValueCode;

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
