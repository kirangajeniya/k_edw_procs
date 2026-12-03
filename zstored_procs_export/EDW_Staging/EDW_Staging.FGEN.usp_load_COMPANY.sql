-- Database: EDW_Staging
-- Schema: FGEN
-- Procedure: usp_load_COMPANY


CREATE PROCEDURE FGEN.usp_load_COMPANY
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
		
		TRUNCATE TABLE EDW_Staging.FGEN.Company;

		--insert all party ids from SG--
        INSERT  INTO EDW_Staging.FGEN.Company 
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
                SELECT  CompanyCode ,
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
                FROM    ( SELECT   DISTINCT
                                    RANK() OVER ( PARTITION BY p.PARTYID ORDER BY ph.SCN DESC ) AS is_current ,
                                    'FSG' + p.PARTYID AS CompanyCode ,
                                    p.FULL_NAME AS CompanyName ,
                                    CASE	WHEN p.TYPE = 'O' THEN p.FULL_NAME 
											WHEN RTRIM(LTRIM(p.FIRST_NAME + p.LAST_NAME))='' THEN p.FULL_NAME
											ELSE p.FIRST_NAME + ' ' + p.LAST_NAME END AS LegalName ,
                                    CAST(ISNULL(pa.LINE1,'') + ISNULL(pa.LINE2,'') + ISNULL(pa.LINE3,'') + ISNULL(pa.LINE4,'') AS VARCHAR(200)) AS AddressName ,
                                    '' AS Address ,
                                    CAST(ISNULL(pa.LINE1, '')AS VARCHAR(200)) AS AddressLine1 ,
                                    CAST(ISNULL(pa.LINE2, '')AS VARCHAR(200)) AS AddressLine2 ,
                                    CAST(ISNULL(pa.LINE3, '')AS VARCHAR(200)) AS AddressLine3 ,
                                    CAST(ISNULL(pa.LINE4, '')AS VARCHAR(200)) AS AddressLine4 ,
                                    'Uncoded' AS AddressLine5 ,
                                    'ASIA' AS DomicileRegion ,
                                    'ASIA' AS DomicileRegionName ,
                                    p.DOMICILE_COUNTRY AS DomicileCountry ,
                                    pa.COUNTRY AS DomicileCountryName ,
                                    'Uncoded' AS DomicileState ,
                                    'Uncoded' AS DomicileStateName ,
                                    pa.ZIP AS PostalCode ,
                                    'Uncoded' AS Fortune500 ,
                                    'Uncoded' AS NAIC ,
                                    'Uncoded' AS MarketCapital ,
                                    'Uncoded' AS AnnualRevenue ,
                                    'Uncoded' AS DunnandBradstreetNumber ,
                                    p.PHONE AS PhoneNumber ,
                                    'Uncoded' AS FaxNumber ,
                                    'Uncoded' AS SICCode ,
                                    'Uncoded' AS Ticker ,
                                    'Uncoded' AS AMBestRating ,
                                    'N' AS BrokerFlag ,
                                    'N' AS InsurerFlag ,
                                    'N' AS AssuredFlag ,
                                    'N' AS RSCBrokerFlag ,
                                    'N' AS OriginalBrokerFlag ,
                                    'N' AS CaptiveFlag ,
                                    'N' AS ReassuredFlag ,
                                    'N' AS ParticipantFlag ,
                                    'N' AS RPIIFlag ,
                                    'Uncoded' AS RPIIEffectiveFrom ,
                                    'Uncoded' AS RPIIEffectiveTo ,
                                    'Uncoded' AS ParentDBNumber ,
                                    'N' AS ClaimantFlag ,
                                    'N' AS CLM_AssuredFlag ,
                                    'N' AS CLM_LossBrokerFlag ,
                                    'N' AS PayeeFlag ,
                                    'N' AS SettlementFlag ,
                                    'N' AS TransactionBrokerFlag ,
                                    'N' AS TransactionInsurerFlag ,
                                    'N' AS TransactionAssuredFlag ,
                                    'N' AS SL_Licence_No ,
                                    'N' AS SLA_Number ,
                                    'Uncoded' AS TotRevenue ,
                                    'N' AS ULCarrierFlag ,
                                    CAST(LOWER(pa.EMAIL) AS VARCHAR(5)) AS EMailAddress ,
                                    'Uncoded' AS Zone ,
                                    'N' AS DRBrokerType ,
                                    'Uncoded' AS DRBrokerDesignation ,
                                    'Uncoded' AS DRPartnerType ,
                                    'Uncoded' AS DRNotForProfitFlag
                          FROM      AW_SRC.FGEN_SG.PARTY p
                                    INNER JOIN AW_SRC.FGEN_SG.PARTY_HIST ph ON p.PARTYID = ph.PARTYID
                                    LEFT JOIN AW_SRC.FGEN_SG.PARTY_TEXT_ADDR_HIST pa ON p.PARTYID = pa.PARTYID
                                                              AND ph.SCN = pa.SCN
                                                              AND pa.PURPOSE = 'M'
                        ) p
                WHERE   p.is_current = 1;

		--insert all party ids from HK--
        INSERT  INTO EDW_Staging.FGEN.Company 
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
                SELECT  CompanyCode ,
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
                FROM    ( SELECT   DISTINCT
                                    RANK() OVER ( PARTITION BY p.PARTYID ORDER BY ph.SCN DESC ) AS is_current ,
                                    'FHK' + p.PARTYID AS CompanyCode ,
                                    p.FULL_NAME AS CompanyName ,
                                    CASE	WHEN p.TYPE = 'O' THEN p.FULL_NAME 
											WHEN RTRIM(LTRIM(p.FIRST_NAME + p.LAST_NAME))='' THEN p.FULL_NAME
											ELSE p.FIRST_NAME + ' ' + p.LAST_NAME END AS LegalName ,
                                    CAST(ISNULL(pa.LINE1,'') + ISNULL(pa.LINE2,'') + ISNULL(pa.LINE3,'') + ISNULL(pa.LINE4,'') AS VARCHAR(200)) AS AddressName ,
                                    '' AS Address ,
                                    CAST(ISNULL(pa.LINE1, '')AS VARCHAR(200)) AS AddressLine1 ,
                                    CAST(ISNULL(pa.LINE2, '')AS VARCHAR(200)) AS AddressLine2 ,
                                    CAST(ISNULL(pa.LINE3, '')AS VARCHAR(200)) AS AddressLine3 ,
                                    CAST(ISNULL(pa.LINE4, '')AS VARCHAR(200)) AS AddressLine4 ,
                                    'Uncoded' AS AddressLine5 ,
                                    'ASIA' AS DomicileRegion ,
                                    'ASIA' AS DomicileRegionName ,
                                    p.DOMICILE_COUNTRY AS DomicileCountry ,
                                    pa.COUNTRY AS DomicileCountryName ,
                                    'Uncoded' AS DomicileState ,
                                    'Uncoded' AS DomicileStateName ,
                                    pa.ZIP AS PostalCode ,
                                    'Uncoded' AS Fortune500 ,
                                    'Uncoded' AS NAIC ,
                                    'Uncoded' AS MarketCapital ,
                                    'Uncoded' AS AnnualRevenue ,
                                    'Uncoded' AS DunnandBradstreetNumber ,
                                    p.PHONE AS PhoneNumber ,
                                    'Uncoded' AS FaxNumber ,
                                    'Uncoded' AS SICCode ,
                                    'Uncoded' AS Ticker ,
                                    'Uncoded' AS AMBestRating ,
                                    'N' AS BrokerFlag ,
                                    'N' AS InsurerFlag ,
                                    'N' AS AssuredFlag ,
                                    'N' AS RSCBrokerFlag ,
                                    'N' AS OriginalBrokerFlag ,
                                    'N' AS CaptiveFlag ,
                                    'N' AS ReassuredFlag ,
                                    'N' AS ParticipantFlag ,
                                    'N' AS RPIIFlag ,
                                    'Uncoded' AS RPIIEffectiveFrom ,
                                    'Uncoded' AS RPIIEffectiveTo ,
                                    'Uncoded' AS ParentDBNumber ,
                                    'N' AS ClaimantFlag ,
                                    'N' AS CLM_AssuredFlag ,
                                    'N' AS CLM_LossBrokerFlag ,
                                    'N' AS PayeeFlag ,
                                    'N' AS SettlementFlag ,
                                    'N' AS TransactionBrokerFlag ,
                                    'N' AS TransactionInsurerFlag ,
                                    'N' AS TransactionAssuredFlag ,
                                    'N' AS SL_Licence_No ,
                                    'N' AS SLA_Number ,
                                    'Uncoded' AS TotRevenue ,
                                    'N' AS ULCarrierFlag ,
                                    CAST(LOWER(pa.EMAIL) AS VARCHAR(5)) AS EMailAddress ,
                                    'Uncoded' AS Zone ,
                                    'N' AS DRBrokerType ,
                                    'Uncoded' AS DRBrokerDesignation ,
                                    'Uncoded' AS DRPartnerType ,
                                    'Uncoded' AS DRNotForProfitFlag
                          FROM      AW_SRC.FGEN_HK.PARTY p
                                    INNER JOIN AW_SRC.FGEN_HK.PARTY_HIST ph ON p.PARTYID = ph.PARTYID
                                    LEFT JOIN AW_SRC.FGEN_HK.PARTY_TEXT_ADDR_HIST pa ON p.PARTYID = pa.PARTYID
                                                              AND ph.SCN = pa.SCN
                                                              AND pa.PURPOSE = 'M'
                        ) p
                WHERE   p.is_current = 1;

--Upsert Company Assured Codes(SG)--
MERGE EDW_Staging.FGEN.Company AS target
USING	(
SELECT	DISTINCT
		c.*
FROM	EDW_Staging.FGEN.Company c
		INNER JOIN AW_SRC.FGEN_SG.IUMPL1A p ON 'FSG' + p.IUWP1_CLI_CD = c.companycode
		) AS source
		ON ( target.CompanyCode = source.companycode )

        WHEN MATCHED THEN
            UPDATE SET
                    AssuredFlag = 'Y' ,
                    target.TransactionAssuredFlag = 'Y'
      
	    WHEN NOT MATCHED THEN
            INSERT ( CompanyCode ,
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
            VALUES ( source.CompanyCode ,
                     source.CompanyName ,
                     source.LegalName ,
                     source.AddressLine1 + source.AddressLine2 + source.AddressLine3 + source.AddressLine4 ,
                     'Uncoded' ,
                     source.AddressLine1 ,
                     source.AddressLine2 ,
                     source.AddressLine3 ,
                     source.AddressLine4 ,
                     'Uncoded' ,
                     'ASIA' ,
                     'ASIA' ,
                     'SINGA' ,
                     'SINGAPORE' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.PostalCode ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.PhoneNumber ,
                     source.FaxNumber ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'N' ,
                     'Y' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Y' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded'
                   );

--Upsert Company Assured Codes(HK)--
MERGE EDW_Staging.FGEN.Company AS target
USING	(
SELECT	DISTINCT
		c.*
FROM	EDW_Staging.FGEN.Company c
		INNER JOIN AW_SRC.FGEN_HK.IUMPL1A p ON 'FHK' + p.IUWP1_CLI_CD = c.companycode
		) AS source
		ON ( target.CompanyCode = source.companycode )

        WHEN MATCHED THEN
            UPDATE SET
                    AssuredFlag = 'Y' ,
                    target.TransactionAssuredFlag = 'Y'
      
	    WHEN NOT MATCHED THEN
            INSERT ( CompanyCode ,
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
            VALUES ( source.CompanyCode ,
                     source.CompanyName ,
                     source.LegalName ,
                     source.AddressLine1 + source.AddressLine2 + source.AddressLine3 + source.AddressLine4 ,
                     'Uncoded' ,
                     source.AddressLine1 ,
                     source.AddressLine2 ,
                     source.AddressLine3 ,
                     source.AddressLine4 ,
                     'Uncoded' ,
                     'ASIA' ,
                     'ASIA' ,
                     'HKONG' ,
                     'HONG KONG' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.PostalCode ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.PhoneNumber ,
                     source.FaxNumber ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'N' ,
                     'Y' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Y' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded'
                   );


--Upsert Company Broker Code(SG)--
MERGE EDW_Staging.FGEN.Company AS target
USING		(
			SELECT	DISTINCT
					c.*
			FROM    EDW_Staging.FGEN.Company c
					INNER JOIN AW_SRC.FGEN_SG.IUMPL1A p ON 'FSG' + p.IUWP1_ACC_CD = c.companycode
			) AS source
			ON ( target.CompanyCode = source.companycode )

        WHEN MATCHED THEN
            UPDATE SET
                    BrokerFlag = 'Y' ,
                    RSCBrokerFlag = 'Y' ,
                    TransactionBrokerFlag = 'Y' ,
                    OriginalBrokerFlag = 'Y'
      
	    WHEN NOT MATCHED THEN
            INSERT ( CompanyCode ,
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
            VALUES ( source.CompanyCode ,
                     source.CompanyName ,
                     source.LegalName ,
                     source.AddressLine1 + source.AddressLine2 + source.AddressLine3 + source.AddressLine4 ,
                     'Uncoded' ,
                     source.AddressLine1 ,
                     source.AddressLine2 ,
                     source.AddressLine3 ,
                     source.AddressLine4 ,
                     'Uncoded' ,
                     'ASIA' ,
                     'ASIA' ,
                     'SINGA' ,
                     'SINGAPORE' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.PostalCode ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.PhoneNumber ,
                     source.FaxNumber ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Y' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Y' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Y' ,
                     'N' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded'
                   );      

--Upsert Company Broker Code(HK)--				   
MERGE EDW_Staging.FGEN.Company AS target
USING		(
			SELECT	DISTINCT
					c.*
			FROM    EDW_Staging.FGEN.Company c
					INNER JOIN AW_SRC.FGEN_HK.IUMPL1A p ON 'FHK' + p.IUWP1_ACC_CD = c.companycode
			) AS source
			ON ( target.CompanyCode = source.companycode )

        WHEN MATCHED THEN
            UPDATE SET
                    BrokerFlag = 'Y' ,
                    RSCBrokerFlag = 'Y' ,
                    TransactionBrokerFlag = 'Y' ,
                    OriginalBrokerFlag = 'Y'
      
	    WHEN NOT MATCHED THEN
            INSERT ( CompanyCode ,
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
            VALUES ( source.CompanyCode ,
                     source.CompanyName ,
                     source.LegalName ,
                     source.AddressLine1 + source.AddressLine2 + source.AddressLine3 + source.AddressLine4 ,
                     'Uncoded' ,
                     source.AddressLine1 ,
                     source.AddressLine2 ,
                     source.AddressLine3 ,
                     source.AddressLine4 ,
                     'Uncoded' ,
                     'ASIA' ,
                     'ASIA' ,
                     'HKONG' ,
                     'HONG KONG' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.PostalCode ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.PhoneNumber ,
                     source.FaxNumber ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Y' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Y' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Y' ,
                     'N' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded'
                   );      

--Upsert Payee Codes(SG) --
MERGE EDW_Staging.FGEN.Company AS target
USING		(
			SELECT	DISTINCT
					c.*
			FROM    EDW_Staging.FGEN.Company c
					INNER JOIN AW_SRC.FGEN_SG.FICC_S_PAY_DTL p ON 'FSG' + p.PAYEE_CODE = c.companycode
			) AS source
			ON ( target.CompanyCode = source.companycode )

        WHEN MATCHED THEN
            UPDATE SET
                    target.PayeeFlag = 'Y' 
      
	    WHEN NOT MATCHED THEN
            INSERT ( CompanyCode ,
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
            VALUES ( source.CompanyCode ,
                     source.CompanyName ,
                     source.LegalName ,
                     source.AddressLine1 + source.AddressLine2 + source.AddressLine3 + source.AddressLine4 ,
                     'Uncoded' ,
                     source.AddressLine1 ,
                     source.AddressLine2 ,
                     source.AddressLine3 ,
                     source.AddressLine4 ,
                     'Uncoded' ,
                     'ASIA' ,
                     'ASIA' ,
                     'SINGA' ,
                     'SINGAPORE' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.PostalCode ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.PhoneNumber ,
                     source.FaxNumber ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Y' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded'
                   );    

--Upsert Payee Codes(HK) --
MERGE EDW_Staging.FGEN.Company AS target
USING		(
			SELECT	DISTINCT
					c.*
			FROM    EDW_Staging.FGEN.Company c
					INNER JOIN AW_SRC.FGEN_HK.FICC_S_PAY_DTL p ON 'FHK' + p.PAYEE_CODE = c.companycode
			) AS source
			ON ( target.CompanyCode = source.companycode )

        WHEN MATCHED THEN
            UPDATE SET
                    target.PayeeFlag = 'Y' 
      
	    WHEN NOT MATCHED THEN
            INSERT ( CompanyCode ,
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
            VALUES ( source.CompanyCode ,
                     source.CompanyName ,
                     source.LegalName ,
                     source.AddressLine1 + source.AddressLine2 + source.AddressLine3 + source.AddressLine4 ,
                     'Uncoded' ,
                     source.AddressLine1 ,
                     source.AddressLine2 ,
                     source.AddressLine3 ,
                     source.AddressLine4 ,
                     'Uncoded' ,
                     'ASIA' ,
                     'ASIA' ,
                     'HKONG' ,
                     'HONG KONG' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.PostalCode ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.PhoneNumber ,
                     source.FaxNumber ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Y' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded'
                   );    
		
		--Update PayeeFlag for SG & HK CompanyCode, if they fall under Cash Payees--		
		MERGE EDW_Staging.FGEN.Company AS target
		USING
			( SELECT	DISTINCT
						c.*
			  FROM      EDW_Staging.FGEN.Company c
						INNER JOIN AW_SRC.FGEN_SG.ACNT_M_MOVM p ON 'FSG'+ RTRIM(LTRIM(p.ACMV_ACC_CD)) = c.CompanyCode
			) AS source
		ON ( target.CompanyCode = source.CompanyCode )
		WHEN MATCHED THEN
			UPDATE SET target.PayeeFlag = 'Y';

		MERGE EDW_Staging.FGEN.Company AS target
		USING
			( SELECT	DISTINCT
						c.*
			  FROM      EDW_Staging.FGEN.Company c
						INNER JOIN AW_SRC.FGEN_HK.ACNT_M_MOVM p ON 'FHK'+ RTRIM(LTRIM(p.ACMV_ACC_CD)) = c.CompanyCode
			) AS source
		ON ( target.CompanyCode = source.CompanyCode )
		WHEN MATCHED THEN
			UPDATE SET target.PayeeFlag = 'Y';
	
	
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


