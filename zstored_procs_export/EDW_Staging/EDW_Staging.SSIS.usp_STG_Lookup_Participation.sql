-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_Lookup_Participation


CREATE PROCEDURE SSIS.usp_STG_Lookup_Participation

AS /*****************************************************************************
			* Purpose:	Conversion SP for d:\ETL_Staging_Scripts\LOOKUP_PARTICIPATION.sql 
			*              
			* Comments: EDW_PREPROD.dbo.LOOKUP_PARTICIPATION_tmp was being used twice that was causing SP compilation
			probelms as the it was being drpped and recreated without columns required in the first usage. Replaced it with temp table
			*			

			  07/24/2009  rmotiani
			* 01/24/12	Vikram Bade			1.00			Initial Script
			* 01/24/12	Vikram Bade			2.00			The table dbo.LOOKUP_PARTICIPATION; is loaded by the Procede Premium Package.
															The Procede package runs before running this procedure.
															So, we need to comment the code which drops and re-creates the table.
															And also, there are quite a few Update statements which relate to GENIUS Data.
															Applied a filter to run these updates ONLY where PolicySource = 'GENIUS'
			 12/28/12	rmm									moved stats from lookup_genius_currencyrates to here for lookup_participation table
			 20150611	KB									Modified ZITH/ZUSP join to be on four part key rather than just two fields.
			 11/17/16	tap									moved call to usp_load_LOOKUP_DRAGON_RI_TREATY to this procedure
	******************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

        SELECT 
	-- policy details
                LTRIM(RTRIM(ZUMA.MAPORF)) PolicyNumber ,
                LTRIM(RTRIM(GPMANU)) PolicyMasterNumber ,
                LTRIM(RTRIM(GPMASE)) PolicyMasterSequence ,
                LTRIM(RTRIM(MAMJCD)) PolicyTypeCode ,
                LTRIM(RTRIM(ZHMJ.MJMJDS)) PolicyType ,
	-- part details
                LTRIM(RTRIM(ZUSP.SPSPPN)) ParticipantNameCode ,
                LTRIM(RTRIM(ZNNA_Name.NANANM)) ParticipantName ,
                CASE ZUSP.SPSPMS
                  WHEN 'Y' THEN 'Y'
                  WHEN '' THEN 'N'
                END MajorParticipantFlag ,
                'N' AS HasMinors ,
                ZUSP.SPSPMT MinorParticipationTypeCode ,
                CASE ZUSP.SPSPMT
                  WHEN '1' THEN 'Major'
                  WHEN '2' THEN 'Minor'
                END MinorParticipationType ,
                ZUSP.SPSPF2 BrokerInsurerFlag ,
                CASE ZUSP.SPSPF2
                  WHEN '1' THEN 'BROKER'
                  WHEN '2' THEN 'INSURER'
                END BrokerInsurer ,
                ZUSP.SPSPSP ShareOfWholePctRef , 
	-- part group details
                ZUSP.SPGSGN pkParticipationGroupNumber ,
                ZUSP.SPGPMT pkMajorParticpationTypeCode ,
                CASE ZUSP.SPGPMT
                  WHEN '1' THEN 'Inward'
                  WHEN '2' THEN 'Reinsurance'
                  WHEN '3' THEN 'Cust Group'
                  WHEN '4' THEN 'RI on RI'
                END MajorParticpationType ,
                ZUSP.SPGPSQ pkParticipationGroupSequence ,
                ZUSP.SPSPSQ pkParticipationSequence ,
                ZUSP.SPSPRP RelatedParticipationSequence ,
                LTRIM(RTRIM(GSPRCO)) ProductCode ,
                GSKPSQ ProductSequence ,
                LTRIM(RTRIM(KPKSLN)) Product ,
                GSKQGQ ProductPartGroupSeq ,
                GSGSGT ParticipationGroupTitle ,
                SRC_GENIUS_DB.dbo.udfConvertDateFromIbm(GPGPSD) EffectiveDate ,
                SRC_GENIUS_DB.dbo.udfConvertDateFromIbm(GPGPED) ExpiryDate ,
                GPGPMS ParticipationGroupMaintStatusCode ,
                GPGPEN PartGroupEndorsement ,
                SRC_GENIUS_DB.dbo.udfConvertDateFromIbm(GPPCRD) VersionCreateDate ,
                GPA676 LeadFollowFlagCode , 
	
	-- share details
                ZUSP.SPSPSP ShareOfWholePct ,
                ZUSP.SPSPWL WrittenLinePct ,
                ZUSP.SPSPWA WrittenLineAmt ,
                ZUSP.SPSPSL SignedLinePct ,
                ZUSP.SPSPES EstimatedSigningPct ,
                ZUSP.SPPCOP WrittenOrderPct ,
                ZUSP.SPSATS SignedOrderPct ,
                ZUSP.SPSPUW ParticipantsReference ,
                ZUSP.SPSPSN SlipNumber ,
                LTRIM(RTRIM(ZUSP_Major.SPSPPN)) MajorParticipantNameCode ,
                LTRIM(RTRIM(ZNNA_NameMajor.NANANM)) MajorParticipantName ,
                ZUSP_Major.SPSPSP MajorShareOfWholePct ,
                ZUSP_Major.SPSPWL MajorWrittenLinePct ,
                ZUSP_Major.SPSPWA MajorWrittenLineAmt ,
                ZUSP_Major.SPSPSL MajorSignedLinePct ,
                ZUSP_Major.SPSPES MajorEstimatedSigningPct ,
                ZUSP_Major.SPPCOP MajorWrittenOrderPct ,
                ZUSP_Major.SPSATS MajorSignedOrderPct ,
                ZUSP.SPDGSQ DeductionGroupSequence , 
	-- acct code details
                IHMPNB AccountMasterSequence ,
                LTRIM(RTRIM(BLMHCD)) AccountCode ,
                BLMECD SubAccountCode ,
                CASE ZUSP.SPSPAF
                  WHEN '1' THEN 'Y'
                  WHEN '2' THEN 'N'
                END AccountFlag ,
                CASE ZUSP.SPSPNR
                  WHEN '0' THEN 'N'
                  WHEN '1' THEN 'Y'
                END NetRetainedFlag ,
                CASE ZUSP.SPSPF1
                  WHEN '0' THEN 'N'
                  WHEN '1' THEN 'Y'
                END AccountSeperately ,
                'GENIUS' AS PolicySource
        INTO    #LOOKUP_PARTICIPATION_tmp
        FROM    SRC_GENIUS_DB.dbo.ZUSPDF00_Participation ZUSP
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSPDF00_Participation ZUSP_Major ON ZUSP.SPGSGN = ZUSP_Major.SPGSGN
                                                              AND ZUSP.SPGPMT = ZUSP_Major.SPGPMT
                                                              AND ZUSP.SPGPSQ = ZUSP_Major.SPGPSQ
                                                              AND ZUSP.SPSPRP = ZUSP_Major.SPSPSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUGPDF00_ParticipationGroupVers ZUGP ON ZUSP.SPGSGN = ZUGP.GPGSGN
                                                              AND ZUSP.SPGPMT = ZUGP.GPGPMT
                                                              AND ZUSP.SPGPSQ = ZUGP.GPGPSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUGSDF00_ParticipationGroup ZUGS ON ZUGP.GPGSGN = ZUGS.GSGSGN
                                                              AND ZUGP.GPGPMT = ZUGS.GSGPMT
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA ON ZUGP.GPMANU = ZUMA.MAMANU
                                                              AND ZUGP.GPMASE = ZUMA.MAMASE
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZPKPDF00_Product ZPKP ON ZUGS.GSPRCO = ZPKP.KPPRCO
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name ZNNA_Name ON ZUSP.SPSPPN = ZNNA_Name.NANACD
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZIIHDF00_AccountLegacyTranslation ZIIH ON ZUSP.SPCOCD = ZIIH.IACOCD
                                                              AND ZUSP.SPLECD = ZIIH.IALECD
                                                              AND ZUSP.SPACID = ZIIH.IAACID
                                                              AND ZUSP.SPSBCD = ZIIH.IASBCD
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZABLDF00_AccountMaster ZABL ON ZIIH.IHMPNB = ZABL.BLMPNB
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name ZNNA_NameMajor ON ZUSP_Major.SPSPPN = ZNNA_NameMajor.NANACD
                INNER JOIN SRC_GENIUS_DB.dbo.ZHMJDF00_MasterMajorType ZHMJ ON ZHMJ.MJMJCD = ZUMA.MAMJCD
        WHERE   GPGPMS = '1' -- Current Version only
                AND ZUSP.SPGPMT = '2' -- RI Records Only Not Inwards
ORDER BY        ZUMA.MAPORF ,
                ZUSP.SPSPRP ,
                ZUSP.SPSPSQ ,
                ZUSP.SPSPPN



        UPDATE  Maj
        SET     HasMinors = 'Y'
        FROM    #LOOKUP_PARTICIPATION_tmp Maj
                INNER JOIN #LOOKUP_PARTICIPATION_tmp Minor ON Maj.pkParticipationGroupNumber = Minor.pkParticipationGroupNumber
                                                              AND Maj.pkMajorParticpationTypeCode = Minor.pkMajorParticpationTypeCode
                                                              AND Maj.pkParticipationGroupSequence = Minor.pkParticipationGroupSequence
                                                              AND Maj.pkParticipationSequence = Minor.RelatedParticipationSequence
                                                              AND Maj.pkParticipationSequence <> Minor.pkParticipationSequence



        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_PARTICIPATION
                ( PolicyNumber ,
                  PolicyMasterNumber ,
                  PolicyMasterSequence ,
                  PolicyTypeCode ,
                  PolicyType ,
                  ParticipantNameCode ,
                  ParticipantName ,
                  MajorParticipantFlag ,
                  HasMinors ,
                  MinorParticipationTypeCode ,
                  MinorParticipationType ,
                  BrokerInsurerFlag ,
                  BrokerInsurer ,
                  ShareOfWholePctRef ,
                  pkParticipationGroupNumber ,
                  pkMajorParticpationTypeCode ,
                  MajorParticpationType ,
                  pkParticipationGroupSequence ,
                  pkParticipationSequence ,
                  RelatedParticipationSequence ,
                  ProductCode ,
                  ProductSequence ,
                  Product ,
                  ProductPartGroupSeq ,
                  ParticipationGroupTitle ,
                  EffectiveDate ,
                  ExpiryDate ,
                  ParticipationGroupMaintStatusCode ,
                  PartGroupEndorsement ,
                  VersionCreateDate ,
                  LeadFollowFlagCode ,
                  ShareOfWholePct ,
                  WrittenLinePct ,
                  WrittenLineAmt ,
                  SignedLinePct ,
                  EstimatedSigningPct ,
                  WrittenOrderPct ,
                  SignedOrderPct ,
                  ParticipantsReference ,
                  SlipNumber ,
                  MajorParticipantNameCode ,
                  MajorParticipantName ,
                  MajorShareOfWholePct ,
                  MajorWrittenLinePct ,
                  MajorWrittenLineAmt ,
                  MajorSignedLinePct ,
                  MajorEstimatedSigningPct ,
                  MajorWrittenOrderPct ,
                  MajorSignedOrderPct ,
                  DeductionGroupSequence ,
                  AccountMasterSequence ,
                  AccountCode ,
                  SubAccountCode ,
                  AccountFlag ,
                  NetRetainedFlag ,
                  AccountSeperately ,
                  PolicySource
                )
                SELECT  PolicyNumber ,
                        PolicyMasterNumber ,
                        PolicyMasterSequence ,
                        PolicyTypeCode ,
                        PolicyType ,
                        ParticipantNameCode ,
                        ParticipantName ,
                        MajorParticipantFlag ,
                        HasMinors ,
                        MinorParticipationTypeCode ,
                        MinorParticipationType ,
                        BrokerInsurerFlag ,
                        BrokerInsurer ,
                        ShareOfWholePctRef ,
                        pkParticipationGroupNumber ,
                        pkMajorParticpationTypeCode ,
                        MajorParticpationType ,
                        pkParticipationGroupSequence ,
                        pkParticipationSequence ,
                        RelatedParticipationSequence ,
                        ProductCode ,
                        ProductSequence ,
                        Product ,
                        ProductPartGroupSeq ,
                        ParticipationGroupTitle ,
                        EffectiveDate ,
                        ExpiryDate ,
                        ParticipationGroupMaintStatusCode ,
                        PartGroupEndorsement ,
                        VersionCreateDate ,
                        LeadFollowFlagCode ,
                        ShareOfWholePct ,
                        WrittenLinePct ,
                        WrittenLineAmt ,
                        SignedLinePct ,
                        EstimatedSigningPct ,
                        WrittenOrderPct ,
                        SignedOrderPct ,
                        ParticipantsReference ,
                        SlipNumber ,
                        MajorParticipantNameCode ,
                        MajorParticipantName ,
                        MajorShareOfWholePct ,
                        MajorWrittenLinePct ,
                        MajorWrittenLineAmt ,
                        MajorSignedLinePct ,
                        MajorEstimatedSigningPct ,
                        MajorWrittenOrderPct ,
                        MajorSignedOrderPct ,
                        DeductionGroupSequence ,
                        AccountMasterSequence ,
                        AccountCode ,
                        SubAccountCode ,
                        AccountFlag ,
                        NetRetainedFlag ,
                        AccountSeperately ,
                        PolicySource
                FROM    #LOOKUP_PARTICIPATION_tmp
                      
             
             
             
                     


        UPDATE  part
        SET     AddressLine1 = co.AddressLine1 ,
                AddressLine2 = co.AddressLine2 ,
                AddressLine3 = co.AddressLine3 ,
                AddressLine4 = co.AddressLine4 ,
                AddressLine5 = co.AddressLine5 ,
                DomicileRegion = co.DomicileRegion ,
                DomicileCountry = co.DomicileCountry ,
                DomicileState = co.DomicileState ,
                DomicileRegionName = co.DomicileRegionName ,
                DomicileCountryName = co.DomicileCountryName ,
                DomicileStateName = co.DomicileStateName ,
                PostalCode = co.PostalCode
        FROM    EDW_PREPROD.dbo.LOOKUP_PARTICIPATION part
                INNER JOIN EDW_Staging.dbo.STG_CBE_Company co ON part.ParticipantNameCode COLLATE SQL_Latin1_General_CP1_CI_AS = co.CompanyCode
--************************************************************************************************************
--Add the Where condition for Policy Source to run this UPDATE ONLY for GENIUS Data. No Updates required for Dragon data
--And LLOYDS data is not yet added  - VIKRAM BADE                      
        WHERE   part.PolicySource = 'GENIUS'
--************************************************************************************************************




        SELECT  PolicyNumber ,
                SUM(ShareOfWholePct) AS totalpercent ,
                ProductPartGroupSeq
        INTO    #lookup_participation
        FROM    EDW_PREPROD.dbo.LOOKUP_PARTICIPATION part
        WHERE   BrokerInsurerFlag <> '1'
                AND PolicyTypeCode = 'TTY'
                AND ParticipantNameCode NOT IN ( 'AWAC', 'AWAE', 'AWAR',
                                                 'AWAU', 'NUIC' )
--************************************************************************************************************
--Add the Where condition for Policy Source to run this UPDATE ONLY for GENIUS Data. No Updates required for Dragon data
--And LLOYDS data is not yet added  - VIKRAM BADE                      
                AND part.PolicySource = 'GENIUS'
--************************************************************************************************************
GROUP BY        PolicyNumber ,
                ProductPartGroupSeq

-- update non aw percentages
        UPDATE  EDW_PREPROD.dbo.LOOKUP_PARTICIPATION
        SET     [TotalPercentExcludingAW] = t.totalpercent ,
                [ParticipantPercentExcludingAW] = CONVERT(DECIMAL(11, 7), ROUND(( p.ShareOfWholePct
                                                              / t.totalpercent ),
                                                              8) * 100) ,
                [Variance] = p.ShareOfWholePct
                - CONVERT(DECIMAL(11, 7), ROUND(( p.ShareOfWholePct
                                                  / t.totalpercent ), 8) * 100)
        FROM    EDW_PREPROD.dbo.LOOKUP_PARTICIPATION p
                INNER JOIN #lookup_participation t ON t.PolicyNumber COLLATE DATABASE_DEFAULT = p.PolicyNumber
                                                      AND t.ProductPartGroupSeq COLLATE DATABASE_DEFAULT = p.ProductPartGroupSeq
        WHERE   p.BrokerInsurerFlag <> '1'
                AND p.PolicyTypeCode = 'TTY'
                AND p.ParticipantNameCode NOT IN ( 'AWAC', 'AWACUS', 'AWAE',
                                                   'AWAR', 'AWAU', 'NUIC' )
--************************************************************************************************************
--Add the Where condition for Policy Source to run this UPDATE ONLY for GENIUS Data. No Updates required for Dragon data
--And LLOYDS data is not yet added  - VIKRAM BADE                      
                AND p.PolicySource = 'GENIUS'
--************************************************************************************************************

-- update others
        UPDATE  EDW_PREPROD.dbo.LOOKUP_PARTICIPATION
        SET     [TotalPercentExcludingAW] = ShareOfWholePct ,
                [ParticipantPercentExcludingAW] = ShareOfWholePct ,
                [Variance] = 0.000000
        WHERE   TotalPercentExcludingAW IS NULL
--************************************************************************************************************
--Add the Where condition for Policy Source to run this UPDATE ONLY for GENIUS Data. No Updates required for Dragon data
--And LLOYDS data is not yet added  - VIKRAM BADE                      
                AND PolicySource = 'GENIUS'
--************************************************************************************************************

        UPDATE  EDW_PREPROD.dbo.LOOKUP_PARTICIPATION
        SET     [ParticipantPercentExcludingAW] = 0.000000
        WHERE   ParticipantNameCode IN ( 'AWAC', 'AWAE', 'AWAR', 'AWAU',
                                         'NUIC' )
--************************************************************************************************************
--Add the Where condition for Policy Source to run this UPDATE ONLY for GENIUS Data. No Updates required for Dragon data
--And LLOYDS data is not yet added  - VIKRAM BADE                      
                AND PolicySource = 'GENIUS'
--************************************************************************************************************

-- update specific European policies as per Johann Hunter Dec-22-2008 
-- WO 32668
        UPDATE  EDW_PREPROD.dbo.LOOKUP_PARTICIPATION
        SET     ParticipantPercentExcludingAW = '31.5790000'
        WHERE   PolicyNumber IN ( 'GC_BDA_B_06', 'GC_DUB_B_06', 'GC_LON_B_06' )
                AND ParticipantNameCode = 'ARCH0012'
--************************************************************************************************************
--Add the Where condition for Policy Source to run this UPDATE ONLY for GENIUS Data. No Updates required for Dragon data
--And LLOYDS data is not yet added  - VIKRAM BADE                      
                AND PolicySource = 'GENIUS'
--************************************************************************************************************

        UPDATE  EDW_PREPROD.dbo.LOOKUP_PARTICIPATION
        SET     ParticipantPercentExcludingAW = '10.5263000'
        WHERE   PolicyNumber IN ( 'GC_BDA_B_06', 'GC_DUB_B_06', 'GC_LON_B_06' )
                AND ParticipantNameCode = 'HARB0008'
--************************************************************************************************************
--Add the Where condition for Policy Source to run this UPDATE ONLY for GENIUS Data. No Updates required for Dragon data
--And LLOYDS data is not yet added  - VIKRAM BADE                      
                AND PolicySource = 'GENIUS'
--************************************************************************************************************

        UPDATE  EDW_PREPROD.dbo.LOOKUP_PARTICIPATION
        SET     ParticipantPercentExcludingAW = '15.7894000'
        WHERE   PolicyNumber IN ( 'GC_BDA_B_06', 'GC_DUB_B_06', 'GC_LON_B_06' )
                AND ParticipantNameCode = 'ODYS0001'
--************************************************************************************************************
--Add the Where condition for Policy Source to run this UPDATE ONLY for GENIUS Data. No Updates required for Dragon data
--And LLOYDS data is not yet added  - VIKRAM BADE                      
                AND PolicySource = 'GENIUS'
--************************************************************************************************************

        UPDATE  EDW_PREPROD.dbo.LOOKUP_PARTICIPATION
        SET     ParticipantPercentExcludingAW = '31.5790000'
        WHERE   PolicyNumber IN ( 'GC_BDA_B_06', 'GC_DUB_B_06', 'GC_LON_B_06' )
                AND ParticipantNameCode = 'PLAT0003'
--************************************************************************************************************
--Add the Where condition for Policy Source to run this UPDATE ONLY for GENIUS Data. No Updates required for Dragon data
--And LLOYDS data is not yet added  - VIKRAM BADE                      
                AND PolicySource = 'GENIUS'
--************************************************************************************************************

        UPDATE  EDW_PREPROD.dbo.LOOKUP_PARTICIPATION
        SET     ParticipantPercentExcludingAW = '10.5263000'
        WHERE   PolicyNumber IN ( 'GC_BDA_B_06', 'GC_DUB_B_06', 'GC_LON_B_06' )
                AND ParticipantNameCode = 'XLRE0001'
--************************************************************************************************************
--Add the Where condition for Policy Source to run this UPDATE ONLY for GENIUS Data. No Updates required for Dragon data
--And LLOYDS data is not yet added  - VIKRAM BADE                      
                AND PolicySource = 'GENIUS'
--************************************************************************************************************

/********************************
Insert Lloyds records
********************************/

        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_PARTICIPATION
                ( PolicyNumber ,
                  PolicyMasterNumber ,
                  PolicyMasterSequence ,
                  PolicyTypeCode ,
                  PolicyType ,
                  ParticipantNameCode ,
                  ParticipantName ,
                  MajorParticipantFlag ,
                  HasMinors ,
                  MinorParticipationTypeCode ,
                  MinorParticipationType ,
                  BrokerInsurerFlag ,
                  BrokerInsurer ,
                  ShareOfWholePctRef ,
                  pkParticipationGroupNumber ,
                  pkMajorParticpationTypeCode ,
                  MajorParticpationType ,
                  pkParticipationGroupSequence ,
                  pkParticipationSequence ,
                  RelatedParticipationSequence ,
                  ProductCode ,
                  ProductSequence ,
                  Product ,
                  ProductPartGroupSeq ,
                  ParticipationGroupTitle ,
                  EffectiveDate ,
                  ExpiryDate ,
                  ParticipationGroupMaintStatusCode ,
                  PartGroupEndorsement ,
                  VersionCreateDate ,
                  LeadFollowFlagCode ,
                  ShareOfWholePct ,
                  WrittenLinePct ,
                  WrittenLineAmt ,
                  SignedLinePct ,
                  EstimatedSigningPct ,
                  WrittenOrderPct ,
                  SignedOrderPct ,
                  ParticipantsReference ,
                  SlipNumber ,
                  MajorParticipantNameCode ,
                  MajorParticipantName ,
                  MajorShareOfWholePct ,
                  MajorWrittenLinePct ,
                  MajorWrittenLineAmt ,
                  MajorSignedLinePct ,
                  MajorEstimatedSigningPct ,
                  MajorWrittenOrderPct ,
                  MajorSignedOrderPct ,
                  DeductionGroupSequence ,
                  AccountMasterSequence ,
                  AccountCode ,
                  SubAccountCode ,
                  AccountFlag ,
                  NetRetainedFlag ,
                  AccountSeperately ,
                  AddressLine1 ,
                  AddressLine2 ,
                  AddressLine3 ,
                  AddressLine4 ,
                  AddressLine5 ,
                  DomicileRegion ,
                  DomicileCountry ,
                  DomicileState ,
                  DomicileRegionName ,
                  DomicileCountryName ,
                  DomicileStateName ,
                  PostalCode ,
                  TotalPercentExcludingAW ,
                  ParticipantPercentExcludingAW ,
                  Variance ,
                  PolicySource ,
                  CessionPercentage ,
                  DirectPolicyNumber ,
                  AssuredCountryCode ,
                  AssuredCountryName
                )
                SELECT  PolicyNumber = SV.uwref ,
                        PolicyMasterNumber = P.PolicyCode ,
                        PolicyMasterSequence = '001' ,
                        PolicyTypeCode = P.PolicyTypeCode ,
                        PolicyType = policytype.PolicyTypeName ,
                        ParticipantNameCode = SV.security_code ,
                        ParticipantName = SV.security_name ,
                        MajorParticipantFlag = 'N' ,
                        HasMinors = 'N' ,
                        MinorParticipationTypeCode = '1' ,
                        MinorParticipationType = 'Major' ,
                        BrokerInsurerFlag = '' ,
                        BrokerInsurer = NULL ,
                        ShareOfWholePctRef = SV.ri_share ,
                        pkParticipationGroupNumber = SV.security_number ,
                        pkMajorParticpationTypeCode = '2' ,
                        MajorParticpationType = 'Reinsurance' ,
                        pkParticipationGroupSequence = '01' ,
                        pkParticipationSequence = '01' ,
                        RelatedParticipationSequence = '01' ,
                        ProductCode = P.ProductCode ,
                        ProductSequence = '001' ,
                        Product = NULL--product.ProductName
                        ,
                        ProductPartGroupSeq = '002' ,
                        ParticipationGroupTitle = 'RI' ,
                        EffectiveDate = P.MasterEndorsementStartDate ,
                        ExpiryDate = P.MasterEndorsementEndDate ,
                        ParticipationGroupMaintStatusCode = '1' ,
                        PartGroupEndorsement = '000' ,
                        VersionCreateDate = P.MasterEndorsementStartDate ,
                        LeadFollowFlagCode = '' ,
                        ShareOfWholePct = SV.ri_share ,
                        WrittenLinePct = 0 ,
                        WrittenLineAmt = 0 ,
                        SignedLinePct = 0 ,
                        EstimatedSigningPct = 0 ,
                        WrittenOrderPct = 100 ,
                        SignedOrderPct = 100 ,
                        ParticipantsReference = '' ,
                        SlipNumber = '' ,
                        MajorParticipantNameCode = SV.security_code ,
                        MajorParticipantName = SV.security_name ,
                        MajorShareOfWholePct = NULL--= SV.ri_share
                        ,
                        MajorWrittenLinePct = 0 ,
                        MajorWrittenLineAmt = 0 ,
                        MajorSignedLinePct = 0 ,
                        MajorEstimatedSigningPct = 0 ,
                        MajorWrittenOrderPct = 100 ,
                        MajorSignedOrderPct = 100 ,
                        DeductionGroupSequence = '' ,
                        AccountMasterSequence = NULL ,
                        AccountCode = NULL ,
                        SubAccountCode = NULL ,
                        AccountFlag = NULL ,
                        NetRetainedFlag = NULL ,
                        AccountSeperately = NULL ,
                        AddressLine1 = NULL ,
                        AddressLine2 = NULL ,
                        AddressLine3 = NULL ,
                        AddressLine4 = NULL ,
                        AddressLine5 = NULL ,
                        DomicileRegion = NULL ,
                        DomicileCountry = NULL ,
                        DomicileState = NULL ,
                        DomicileRegionName = NULL ,
                        DomicileCountryName = NULL ,
                        DomicileStateName = NULL ,
                        PostalCode = NULL ,
                        TotalPercentExcludingAW = 0 ,
                        ParticipantPercentExcludingAW = 0 ,
                        Variance = 0 ,
                        PolicySource = 'OPENBOX' ,
                        CessionPercentage = RIAttach.CESS_PER ,
                        DirectPolicyNumber = RIAttach.DirectPolicyNumber ,
                        AssuredCountryCode = RIAttach.AssuredCountryCode ,
                        AssuredCountryName = RIAttach.AssuredCountryName
                FROM    SRC_LLOYDS_DB.dbo.ri_securities_view SV
                        JOIN EDW_Staging.dbo.STG_CBE_Policy_LLYDS_RI P ON P.lPolicyKey = SV.r3_n_omr
                        JOIN EDW_Staging.dbo.STG_CBE_RIAttachments_LLYDS RIAttach ON RIAttach.r3_n_omr = SV.r3_n_omr
                        LEFT JOIN EDW_Staging.dbo.STG_CBE_PolicyType_LLYDS policytype ON P.PolicyTypeCode = policytype.PolicyTypeCode
                        LEFT JOIN EDW_Staging.dbo.STG_CBE_Product_LLYDS product ON P.ProductCode = product.ProductCode
                where P.PolicyCode <> '-9999'

        DROP TABLE #LOOKUP_PARTICIPATION_tmp
        DROP TABLE #lookup_participation

		EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_RI_TREATY;
						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.DAY
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH		

