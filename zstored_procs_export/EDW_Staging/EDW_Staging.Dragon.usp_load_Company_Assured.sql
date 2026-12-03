-- Database: EDW_Staging
-- Schema: Dragon
-- Procedure: usp_load_Company_Assured

--	EDW-2128
CREATE PROCEDURE Dragon.usp_load_Company_Assured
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
		
		-- Legacy table to be reviewed and removed 
					-- build lookups
            TRUNCATE TABLE EDW_Staging.dbo.MAP_DRW_ASSURED

            INSERT  INTO EDW_Staging.dbo.MAP_DRW_ASSURED
                    ( CompanyCode ,
                      CompanyName ,
                      LegalName ,
                      AddressName ,
                      Address ,
                      AddressLine1 ,
                      AddressLine2 ,
                      AddressLine3 ,
                      AddressLine4 ,
                      AddressLine5 ,
                      DomicileRegion ,
                      DomicileRegionName ,
                      DomicileCountry ,
                      DomicileCountryName ,
                      DomicileState ,
                      PostalCode ,
                      Fortune500 ,
                      NAIC ,
                      MarketCapital ,
                      AnnualRevenue ,
                      DunnandBradstreetNumber ,
                      PhoneNumber ,
                      FaxNumber ,
                      SICCode ,
                      Ticker ,
                      AMBestRating ,
                      BrokerFlag ,
                      InsurerFlag ,
                      AssuredFlag ,
                      RSCBrokerFlag ,
                      OriginalBrokerFlag ,
                      CaptiveFlag ,
                      ReassuredFlag ,
                      ParticipantFlag ,
                      RPIIFlag ,
                      RPIIEffectiveFrom ,
                      RPIIEffectiveTo ,
                      ParentDBNumber ,
                      ClaimantFlag ,
                      CLM_AssuredFlag ,
                      CLM_LossBrokerFlag ,
                      PayeeFlag ,
                      SettlementFlag ,
                      TransactionBrokerFlag ,
                      TransactionInsurerFlag ,
                      TransactionAssuredFlag ,
                      SL_Licence_No ,
                      SLA_Number ,
                      TotRevenue ,
                      ULCarrierFlag ,
                      EMailAddress ,
                      Zone ,
                      DRBrokerType ,
                      DRBrokerDesignation ,
                      DRPartnerType ,
                      DRNotForProfitFlag
                    )
                    SELECT  CompanyCode = 'DRA' + ACCID ,
                            CompanyName = LEFT(accname,200) ,
                            LegalName = LEFT(acclegalname,200) ,
                            AddressName = LEFT(acclegalname, 30) ,
                            Address = LEFT(COALESCE(accaddress1, '') + ', '
                                             + CASE WHEN accaddress2 IS NULL
                                                    THEN ''
                                                    ELSE accaddress2 + ', '
                                               END + COALESCE(acccity, '')
                                             + ', ' + COALESCE(accstate, '')
                                             + ' ' + COALESCE(acczip, ''), 200) ,
                            AddressLine1 = LEFT(accaddress1,200) ,
                            AddressLine2 = ISNULL(LEFT(accaddress2,200),'Uncoded') ,
                            AddressLine3 = acccity ,
                            AddressLine4 = 'Uncoded' ,
                            AddressLine5 = 'Uncoded' ,
                            DomicileRegion = case when ACCCOUNTRY = 'Bermuda' then 'CARIB'
                                                  when ACCCOUNTRY = 'Canada' then 'NAMER'
                                                  when ACCCOUNTRY = 'France' then 'EUROP'
                                                  when ACCCOUNTRY = 'Germany' then 'EUROP'
                                                  when ACCCOUNTRY = 'Gibraltar' then 'EUROP'
                                                  when ACCCOUNTRY = 'Ireland' then 'EUROP'
                                                  when ACCCOUNTRY = 'Italy' then 'EUROP'
                                                  when ACCCOUNTRY = 'Luxembourg' then 'EUROP'
                                                  when ACCCOUNTRY = 'Malta' then 'EUROP'
                                                  when ACCCOUNTRY = 'Mexico' then 'CAMER'
                                                  when ACCCOUNTRY = 'Spain' then 'EUROP'
                                                  when ACCCOUNTRY = 'Switzerland' then 'EUROP'
                                                  when ACCCOUNTRY = 'United Kingdom' then 'EUROP'
                                                  when ACCCOUNTRY = 'United States' then 'NAMER'
                                                  else 'NAMER' end,
                            DomicileRegionName = case when ACCCOUNTRY = 'Bermuda' then 'CARIBBEAN'
                                                      when ACCCOUNTRY = 'Canada' then 'NORTH AMERICA'
                                                      when ACCCOUNTRY = 'France' then 'EUROPE'
                                                      when ACCCOUNTRY = 'Germany' then 'EUROPE'
                                                      when ACCCOUNTRY = 'Gibraltar' then 'EUROPE'
                                                      when ACCCOUNTRY = 'Ireland' then 'EUROPE'
                                                      when ACCCOUNTRY = 'Italy' then 'EUROPE'
                                                      when ACCCOUNTRY = 'Luxembourg' then 'EUROPE'
                                                      when ACCCOUNTRY = 'Malta' then 'EUROPE'
                                                      when ACCCOUNTRY = 'Mexico' then 'CENTRAL AMERICA'
                                                      when ACCCOUNTRY = 'Spain' then 'EUROPE'
                                                      when ACCCOUNTRY = 'Switzerland' then 'EUROPE'
                                                      when ACCCOUNTRY = 'United Kingdom' then 'EUROPE'
                                                      when ACCCOUNTRY = 'United States' then 'NORTH AMERICA'
                                                      else 'NORTH AMERICA' end,
                            DomicileCountry = case when ACCCOUNTRY = 'Bermuda' then 'BERMU'
                                                   when ACCCOUNTRY = 'Canada' then 'CANAD'
                                                   when ACCCOUNTRY = 'France' then 'FRANC'
                                                   when ACCCOUNTRY = 'Germany' then 'GERMA'
                                                   when ACCCOUNTRY = 'Gibraltar' then 'GIBRA'
                                                   when ACCCOUNTRY = 'Ireland' then 'IRE'
                                                   when ACCCOUNTRY = 'Italy' then 'ITALY'
                                                   when ACCCOUNTRY = 'Luxembourg' then 'LUXEM'
                                                   when ACCCOUNTRY = 'Malta' then 'MALTA'
                                                   when ACCCOUNTRY = 'Mexico' then 'MEXIC'
                                                   when ACCCOUNTRY = 'Spain' then 'SPAIN'
                                                   when ACCCOUNTRY = 'Switzerland' then 'SWITZ'
                                                   when ACCCOUNTRY = 'United Kingdom' then 'UK'
                                                   when ACCCOUNTRY = 'United States' then 'USA'
                                                   else 'USA' end,
                            DomicileCountryName = case when ACCCOUNTRY = 'Bermuda' then 'BERMUDA'
                                                       when ACCCOUNTRY = 'Canada' then 'CANADA'
                                                       when ACCCOUNTRY = 'France' then 'FRANCE'
                                                       when ACCCOUNTRY = 'Germany' then 'GERMANY'
                                                       when ACCCOUNTRY = 'Gibraltar' then 'GIBRALTAR'
                                                       when ACCCOUNTRY = 'Ireland' then 'IRELAND'
                                                       when ACCCOUNTRY = 'Italy' then 'ITALY'
                                                       when ACCCOUNTRY = 'Luxembourg' then 'LUXEMBOURG'
                                                       when ACCCOUNTRY = 'Malta' then 'MALTA'
                                                       when ACCCOUNTRY = 'Mexico' then 'MEXICO'
                                                       when ACCCOUNTRY = 'Spain' then 'SPAIN'
                                                       when ACCCOUNTRY = 'Switzerland' then 'SWITZERLAND'
                                                       when ACCCOUNTRY = 'United Kingdom' then 'UNITED KINGDOM'
                                                       when ACCCOUNTRY = 'United States' then 'UNITED STATES OF AMERICA'
                                                       else 'UNITED STATES OF AMERICA' end,
                            DomicileState = case when accstate = 'England' then 'UKENG'
                                                 when accstate = 'Scotland' then 'UKSCO'
                                                 when accstate = 'Guernsey' then 'UKGU'
                                                 when accstate = 'Isle of Man' then 'UKIM'
                                                 when accstate = 'Isle of Wight' then 'UKIW'
                                                 when accstate = 'Jersey' then 'UKJE'
                                                 when accstate = 'Northern Ireland' then 'UKNI'
                                                 when accstate = 'Wales' then 'UKWA'
                                                 when accstate = 'QC' then 'QB'
                                                 else LEFT(accstate,10) end,
                            PostalCode = ISNULL(acczip, 'Uncoded') ,
                            Fortune500 = 'Uncoded' ,
                            NAIC = ISNULL(accnaics_code, 'Uncoded') ,
                            MarketCapital = 'Uncoded' ,
                            AnnualRevenue = 'Uncoded' ,
                            DunnandBradstreetNumber = ISNULL(accdandbnumber, 'Uncoded') ,
                            PhoneNumber = ISNULL(accphone, 'Uncoded') ,
                            FaxNumber = ISNULL(accfax, 'Uncoded') ,
                            SICCode = 'Uncoded' ,
                            Ticker = ISNULL(ACCTICKER, 'Uncoded') ,
                            AMBestRating = 'Uncoded' ,
                            BrokerFlag = 'N' ,
                            InsurerFlag = 'N' ,
                            AssuredFlag = 'Y' ,
                            RSCBrokerFlag = 'N' ,
                            OriginalBrokerFlag = 'N' ,
                            CaptiveFlag = 'N' ,
                            ReassuredFlag = 'N' ,
                            ParticipantFlag = 'N' ,
                            RPIIFlag = 'N' ,
                            RPIIEffectiveFrom = '01/01/1900' ,
                            RPIIEffectiveTo = '01/01/1900' ,
                            ParentDBNumber = '-9999' ,
                            ClaimantFlag = 'N' ,
                            CLM_AssuredFlag = 'N' ,
                            CLM_LossBrokerFlag = 'N' ,
                            PayeeFlag = 'N' ,
                            SettlementFlag = 'N' ,
                            TransactionBrokerFlag = 'N' ,
                            TransactionInsurerFlag = 'N' ,
                            TransactionAssuredFlag = 'Y' ,
                            SL_Licence_No = 'Uncoded' ,
                            SLA_Number = 'Uncoded' ,
                            TotRevenue = 'Uncoded' ,
                            ULCarrierFlag = 'N' ,
                            EMailAddress = ISNULL(accemail, 'Uncoded') ,
                            Zone = 'Uncoded' ,
                            DRBrokerType = 'Uncoded' ,
                            DRBrokerDesignation = 'Uncoded' ,
                            DRPartnerType = 'Uncoded' ,
                            DRNotForProfitFlag = accnfp
                    FROM    SRC_DRW_DB.dbo.V_EDW_ACCOUNT_FULL_WITH_CDC

-- CLEANUP 
            DELETE  FROM EDW_Staging.dbo.MAP_DRW_ASSURED
            WHERE   companyname IS NULL

            UPDATE  EDW_Staging.dbo.MAP_DRW_ASSURED
            SET     domicilestate = 'MISC'
            WHERE   domicilestate IS NULL
                    OR domicilestate NOT IN (
                    SELECT  RISK_LOC_ST_CD collate database_default
                    FROM    EDW_PREPROD.cognos.ATT_RISK_LOC_ST
                    WHERE	END_DATE = '12/31/9999')

            UPDATE  EDW_Staging.dbo.MAP_DRW_ASSURED
            SET     domicilestatename = ds.BE_NAME
            FROM    EDW_Staging.dbo.MAP_DRW_ASSURED dra
                    INNER JOIN EDW_PREPROD.cognos.ATT_RISK_LOC_ST ds ON
						dra.domicilestate = ds.RISK_LOC_ST_CD collate database_default and ds.END_DATE = '12/31/9999'

            UPDATE  EDW_Staging.dbo.MAP_DRW_ASSURED
            SET     CompanyName = LEFT(companyname, PATINDEX('%;%', CompanyName) - 1)
            FROM    EDW_Staging.dbo.MAP_DRW_ASSURED
            WHERE   PATINDEX('%;%', CompanyName) > 0

            UPDATE  EDW_Staging.dbo.MAP_DRW_ASSURED
            SET     LegalName = LEFT(LegalName, PATINDEX('%;%', LegalName) - 1)
            FROM    EDW_Staging.dbo.MAP_DRW_ASSURED
            WHERE   PATINDEX('%;%', LegalName) > 0

            UPDATE  EDW_Staging.dbo.MAP_DRW_ASSURED
            SET     AddressName = LEFT(AddressName, PATINDEX('%;%', AddressName) - 1)
            FROM    EDW_Staging.dbo.MAP_DRW_ASSURED
            WHERE   PATINDEX('%;%', AddressName) > 0

            UPDATE  EDW_Staging.dbo.MAP_DRW_ASSURED
            SET     Address = REPLACE(Address, ',', '')

            UPDATE  EDW_Staging.dbo.MAP_DRW_ASSURED
            SET     AddressName = REPLACE(AddressName, ',', '')

            UPDATE  EDW_Staging.dbo.MAP_DRW_ASSURED
            SET     CompanyName = REPLACE(CompanyName, ',', '')

            UPDATE  EDW_Staging.dbo.MAP_DRW_ASSURED
            SET     LegalName = REPLACE(LegalName, ',', '')

            UPDATE  EDW_Staging.dbo.MAP_DRW_ASSURED
            SET     Address = REPLACE(Address, ';', ' ')

            UPDATE  EDW_Staging.dbo.MAP_DRW_ASSURED
            SET     AddressLine1 = REPLACE(AddressLine1, ';', ' ')

            UPDATE  EDW_Staging.dbo.MAP_DRW_ASSURED
            SET     AddressLine2 = REPLACE(AddressLine2, ';', ' ')

            UPDATE  EDW_Staging.dbo.MAP_DRW_ASSURED
            SET     AddressLine3 = REPLACE(AddressLine3, ';', ' ')
            
-- remove quotation marks
            UPDATE  EDW_Staging.dbo.MAP_DRW_ASSURED
            SET     companyname = REPLACE(REPLACE(REPLACE(companyname,CHAR(13), ''),CHAR(10), ''), '"', '') ,
                    legalname = REPLACE(REPLACE(REPLACE(legalname, CHAR(13),''), CHAR(10), ''),'"', '') ,
                    addressname = REPLACE(REPLACE(REPLACE(addressname,CHAR(13), ''),CHAR(10), ''), '"', '') ,
                    addressline1 = REPLACE(REPLACE(REPLACE(addressline1,CHAR(13), ''),CHAR(10), ''), '"', '') ,
                    addressline2 = REPLACE(REPLACE(REPLACE(addressline2,CHAR(13), ''),CHAR(10), ''), '"', '')
            FROM    EDW_Staging.dbo.MAP_DRW_ASSURED

		-- End Legacy table

		DELETE EDW_Staging.Dragon.Company WHERE AssuredFlag='Y' OR TransactionAssuredFlag='Y'

        INSERT  INTO EDW_Staging.Dragon.Company 
		(
						CompanyCode ,
                        CompanyName ,
                        LegalName ,
                        AddressName ,
                        Address ,
                        AddressLine1 ,
                        AddressLine2 ,
                        AddressLine3 ,
                        AddressLine4 ,
                        AddressLine5 ,
                        DomicileRegion ,
                        DomicileRegionName ,
                        DomicileCountry ,
                        DomicileCountryName ,
                        DomicileState ,
                        DomicileStateName ,
                        PostalCode ,
                        Fortune500 ,
                        NAIC ,
                        MarketCapital ,
                        AnnualRevenue ,
                        DunnandBradstreetNumber ,
                        PhoneNumber ,
                        FaxNumber ,
                        SICCode ,
                        Ticker ,
                        AMBestRating ,
                        BrokerFlag ,
                        InsurerFlag ,
                        AssuredFlag ,
                        RSCBrokerFlag ,
                        OriginalBrokerFlag ,
                        CaptiveFlag ,
                        ReassuredFlag ,
                        ParticipantFlag ,
                        RPIIFlag ,
                        RPIIEffectiveFrom ,
                        RPIIEffectiveTo ,
                        ParentDBNumber ,
                        ClaimantFlag ,
                        CLM_AssuredFlag ,
                        CLM_LossBrokerFlag ,
                        PayeeFlag ,
                        SettlementFlag ,
                        TransactionBrokerFlag ,
                        TransactionInsurerFlag ,
                        TransactionAssuredFlag ,
                        SL_Licence_No ,
                        SLA_Number ,
                        TotRevenue ,
                        ULCarrierFlag ,
                        EMailAddress ,
                        Zone ,
                        DRBrokerType ,
                        DRBrokerDesignation ,
                        DRPartnerType ,
                        DRNotForProfitFlag
		)
                SELECT  
						'DRA' + ACCID AS CompanyCode ,
                        LEFT(accname,200) AS CompanyName ,
                        LEFT(acclegalname,200) AS LegalName ,
                        LEFT(acclegalname, 30) AS AddressName ,
                        LEFT(COALESCE(accaddress1, '') + ', '
                                             + CASE WHEN accaddress2 IS NULL
                                                    THEN ''
                                                    ELSE accaddress2 + ', '
                                               END + COALESCE(acccity, '')
                                             + ', ' + COALESCE(accstate, '')
                                             + ' ' + COALESCE(acczip, ''), 200) AS Address ,
                        LEFT(accaddress1,200) AS AddressLine1 ,
                        ISNULL(LEFT(accaddress2,200),'Uncoded') AS AddressLine2 ,
                        acccity AS AddressLine3 ,
                        'Uncoded' AS AddressLine4 ,
                        'Uncoded' AS AddressLine5 ,
                        case when ACCCOUNTRY = 'Bermuda' then 'CARIB'
                                                  when ACCCOUNTRY = 'Canada' then 'NAMER'
                                                  when ACCCOUNTRY = 'France' then 'EUROP'
                                                  when ACCCOUNTRY = 'Germany' then 'EUROP'
                                                  when ACCCOUNTRY = 'Gibraltar' then 'EUROP'
                                                  when ACCCOUNTRY = 'Ireland' then 'EUROP'
                                                  when ACCCOUNTRY = 'Italy' then 'EUROP'
                                                  when ACCCOUNTRY = 'Luxembourg' then 'EUROP'
                                                  when ACCCOUNTRY = 'Malta' then 'EUROP'
                                                  when ACCCOUNTRY = 'Mexico' then 'CAMER'
                                                  when ACCCOUNTRY = 'Spain' then 'EUROP'
                                                  when ACCCOUNTRY = 'Switzerland' then 'EUROP'
                                                  when ACCCOUNTRY = 'United Kingdom' then 'EUROP'
                                                  when ACCCOUNTRY = 'United States' then 'NAMER'
                                                  else 'NAMER' END AS DomicileRegion ,
                        case when ACCCOUNTRY = 'Bermuda' then 'CARIBBEAN'
                                                      when ACCCOUNTRY = 'Canada' then 'NORTH AMERICA'
                                                      when ACCCOUNTRY = 'France' then 'EUROPE'
                                                      when ACCCOUNTRY = 'Germany' then 'EUROPE'
                                                      when ACCCOUNTRY = 'Gibraltar' then 'EUROPE'
                                                      when ACCCOUNTRY = 'Ireland' then 'EUROPE'
                                                      when ACCCOUNTRY = 'Italy' then 'EUROPE'
                                                      when ACCCOUNTRY = 'Luxembourg' then 'EUROPE'
                                                      when ACCCOUNTRY = 'Malta' then 'EUROPE'
                                                      when ACCCOUNTRY = 'Mexico' then 'CENTRAL AMERICA'
                                                      when ACCCOUNTRY = 'Spain' then 'EUROPE'
                                                      when ACCCOUNTRY = 'Switzerland' then 'EUROPE'
                                                      when ACCCOUNTRY = 'United Kingdom' then 'EUROPE'
                                                      when ACCCOUNTRY = 'United States' then 'NORTH AMERICA'
                                                      else 'NORTH AMERICA' END AS DomicileRegionName ,
                        case when ACCCOUNTRY = 'Bermuda' then 'BERMU'
                                                   when ACCCOUNTRY = 'Canada' then 'CANAD'
                                                   when ACCCOUNTRY = 'France' then 'FRANC'
                                                   when ACCCOUNTRY = 'Germany' then 'GERMA'
                                                   when ACCCOUNTRY = 'Gibraltar' then 'GIBRA'
                                                   when ACCCOUNTRY = 'Ireland' then 'IRE'
                                                   when ACCCOUNTRY = 'Italy' then 'ITALY'
                                                   when ACCCOUNTRY = 'Luxembourg' then 'LUXEM'
                                                   when ACCCOUNTRY = 'Malta' then 'MALTA'
                                                   when ACCCOUNTRY = 'Mexico' then 'MEXIC'
                                                   when ACCCOUNTRY = 'Spain' then 'SPAIN'
                                                   when ACCCOUNTRY = 'Switzerland' then 'SWITZ'
                                                   when ACCCOUNTRY = 'United Kingdom' then 'UK'
                                                   when ACCCOUNTRY = 'United States' then 'USA'
                                                   else 'USA' END AS DomicileCountry ,
                        case when ACCCOUNTRY = 'Bermuda' then 'BERMUDA'
                                                       when ACCCOUNTRY = 'Canada' then 'CANADA'
                                                       when ACCCOUNTRY = 'France' then 'FRANCE'
                                                       when ACCCOUNTRY = 'Germany' then 'GERMANY'
                                                       when ACCCOUNTRY = 'Gibraltar' then 'GIBRALTAR'
                                                       when ACCCOUNTRY = 'Ireland' then 'IRELAND'
                                                       when ACCCOUNTRY = 'Italy' then 'ITALY'
                                                       when ACCCOUNTRY = 'Luxembourg' then 'LUXEMBOURG'
                                                       when ACCCOUNTRY = 'Malta' then 'MALTA'
                                                       when ACCCOUNTRY = 'Mexico' then 'MEXICO'
                                                       when ACCCOUNTRY = 'Spain' then 'SPAIN'
                                                       when ACCCOUNTRY = 'Switzerland' then 'SWITZERLAND'
                                                       when ACCCOUNTRY = 'United Kingdom' then 'UNITED KINGDOM'
                                                       when ACCCOUNTRY = 'United States' then 'UNITED STATES OF AMERICA'
                                                       else 'UNITED STATES OF AMERICA' END AS DomicileCountryName ,
                        case when accstate = 'England' then 'UKENG'
                                                 when accstate = 'Scotland' then 'UKSCO'
                                                 when accstate = 'Guernsey' then 'UKGU'
                                                 when accstate = 'Isle of Man' then 'UKIM'
                                                 when accstate = 'Isle of Wight' then 'UKIW'
                                                 when accstate = 'Jersey' then 'UKJE'
                                                 when accstate = 'Northern Ireland' then 'UKNI'
                                                 when accstate = 'Wales' then 'UKWA'
                                                 when accstate = 'QC' then 'QB'
                                                 else LEFT(accstate,10) END AS DomicileState ,
                        'Uncoded' AS DomicileStateName ,
                        ISNULL(acczip, 'Uncoded')  AS PostalCode ,
                        'Uncoded' AS Fortune500 ,
                        ISNULL(accnaics_code, 'Uncoded')  AS NAIC ,
                        'Uncoded' MarketCapital ,
                        'Uncoded' AnnualRevenue ,
                        ISNULL(accdandbnumber, 'Uncoded')  AS DunnandBradstreetNumber ,
                        ISNULL(accphone, 'Uncoded') AS PhoneNumber ,
                        ISNULL(accfax, 'Uncoded') AS FaxNumber ,
                        'Uncoded'  as SICCode ,
                        ISNULL(ACCTICKER, 'Uncoded') AS Ticker ,
                        'Uncoded' AS AMBestRating ,
                        'N' AS BrokerFlag ,
                        'N' AS InsurerFlag ,
                        'Y' AS AssuredFlag ,
                        'N' AS RSCBrokerFlag ,
                        'N' AS OriginalBrokerFlag ,
                        'N' AS CaptiveFlag ,
                        'N' AS ReassuredFlag ,
                        'N' AS ParticipantFlag ,
                        'N' AS RPIIFlag ,
                        '01/01/1900' AS RPIIEffectiveFrom ,
                        '01/01/1900' AS RPIIEffectiveTo ,
                        '-9999' AS ParentDBNumber ,
                        'N' AS ClaimantFlag ,
                        'N' AS CLM_AssuredFlag ,
                        'N' AS CLM_LossBrokerFlag ,
                        'N' AS PayeeFlag ,
                        'N' AS SettlementFlag ,
                        'N' AS TransactionBrokerFlag ,
                        'N' AS TransactionInsurerFlag ,
                        'Y' AS TransactionAssuredFlag ,
                        'Uncoded' AS SL_Licence_No ,
                        'Uncoded' AS SLA_Number ,
                        'Uncoded' AS TotRevenue ,
                        'N' AS ULCarrierFlag ,
                        ISNULL(accemail, 'Uncoded') AS EMailAddress ,
                        'Uncoded' AS Zone ,
                        'Uncoded' AS DRBrokerType ,
                        'Uncoded' AS DRBrokerDesignation ,
                        'Uncoded' AS DRPartnerType ,
                        accnfp as DRNotForProfitFlag
                FROM   
						SRC_DRW_DB.dbo.V_EDW_ACCOUNT_delta
											
-- DATA CLEANUP 
            DELETE  FROM EDW_Staging.Dragon.Company
            WHERE   companyname IS NULL

            UPDATE  EDW_Staging.Dragon.Company
            SET     domicilestate = 'MISC'
            WHERE   domicilestate IS NULL
                    OR domicilestate NOT IN (
                    SELECT  RISK_LOC_ST_CD collate database_default
                    FROM    EDW_PREPROD.cognos.att_risk_loc_st
                    WHERE	END_DATE = '12/31/9999')

            UPDATE  EDW_Staging.Dragon.Company
            SET     domicilestatename = ds.BE_NAME
            FROM    EDW_Staging.Dragon.Company dra
                    INNER JOIN EDW_PREPROD.cognos.att_risk_loc_st ds ON
						dra.domicilestate = ds.RISK_LOC_ST_CD collate database_default and ds.END_DATE = '12/31/9999'

            UPDATE  EDW_Staging.Dragon.Company
            SET     CompanyName = LEFT(companyname, PATINDEX('%;%', CompanyName) - 1)
            FROM    EDW_Staging.Dragon.Company
            WHERE   PATINDEX('%;%', CompanyName) > 0

            UPDATE  EDW_Staging.Dragon.Company
            SET     LegalName = LEFT(LegalName, PATINDEX('%;%', LegalName) - 1)
            FROM    EDW_Staging.Dragon.Company
            WHERE   PATINDEX('%;%', LegalName) > 0

            UPDATE  EDW_Staging.Dragon.Company
            SET     AddressName = LEFT(AddressName, PATINDEX('%;%', AddressName) - 1)
            FROM    EDW_Staging.Dragon.Company
            WHERE   PATINDEX('%;%', AddressName) > 0

            UPDATE  EDW_Staging.Dragon.Company
            SET     
					Address = REPLACE(Address, ',', ''),
					AddressName = REPLACE(AddressName, ',', ''),
					CompanyName = REPLACE(CompanyName, ',', ''),
					LegalName = REPLACE(LegalName, ',', '')

            UPDATE  EDW_Staging.Dragon.Company
            SET     
					Address = REPLACE(Address, ';', ' '),
					AddressLine1 = REPLACE(AddressLine1, ';', ' '),
					AddressLine2 = REPLACE(AddressLine2, ';', ' '),
					AddressLine3 = REPLACE(AddressLine3, ';', ' ')
            
-- remove quotation marks
            UPDATE  EDW_Staging.Dragon.Company
            SET     companyname = REPLACE(REPLACE(REPLACE(companyname,CHAR(13), ''),CHAR(10), ''), '"', '') ,
                    legalname = REPLACE(REPLACE(REPLACE(legalname, CHAR(13),''), CHAR(10), ''),'"', '') ,
                    addressname = REPLACE(REPLACE(REPLACE(addressname,CHAR(13), ''),CHAR(10), ''), '"', '') ,
                    addressline1 = REPLACE(REPLACE(REPLACE(addressline1,CHAR(13), ''),CHAR(10), ''), '"', '') ,
                    addressline2 = REPLACE(REPLACE(REPLACE(addressline2,CHAR(13), ''),CHAR(10), ''), '"', '')
            FROM    EDW_Staging.Dragon.Company


		


		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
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

