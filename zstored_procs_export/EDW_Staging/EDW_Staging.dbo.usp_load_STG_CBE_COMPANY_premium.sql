-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_STG_CBE_COMPANY_premium


CREATE PROCEDURE   dbo.usp_load_STG_CBE_COMPANY_premium
AS ​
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
​
    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;
​
    BEGIN TRY 
​
        BEGIN TRANSACTION; 
		
		TRUNCATE TABLE EDW_Staging.dbo.STG_CBE_Company_Premium;

		--1. Stage Singapore Company Codes--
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
					LEFT JOIN AW_SRC.premium_singapore.clm300 cr ON c.claim = cr.claim
            WHERE    
                    (
                    CAST(c.entdat AS DATE) >= '2015-04-01'
                    OR CAST(ISNULL(gp.trndat,gp.entdat) AS DATE) >= '2015-04-01'
                    OR CAST(ISNULL(gr.trndat,gr.entdat) AS DATE) >= '2015-04-01'
                    OR CAST(ISNULL(cp.trndat,cp.entdat) AS DATE) >= '2015-04-01'
					OR CAST(cr.entdat AS DATE) >= '2015-04-01'
                    )
                    
        /*Create dataset for post acquisition policies*/
        IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('TEMPDB.DBO.#postacquisition_policy') )
        DROP TABLE #postacquisition_policy;

        SELECT  DISTINCT
                p.policy AS policy ,
                p.rencnt AS rencnt
        INTO    #postacquisition_policy
        FROM    AW_SRC.premium_singapore.uwm100 p
				INNER JOIN EDW_Staging.premium_sg.policy_postacquisition pa ON pa.policy = p.policy AND pa.rencnt = p.rencnt

		CREATE INDEX temp ON #postacquisition_policy(policy,rencnt) ;

-------------------------Payee Codes and Claimant Codes-------------------------
        INSERT  INTO EDW_Staging.dbo.STG_CBE_Company_Premium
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
                SELECT payee.* 
				FROM 
				(
				SELECT DISTINCT
                        'PSG' + CONVERT(VARCHAR(50), LTRIM(RTRIM(bc.claim)))
                        + CONVERT(VARCHAR(10), LTRIM(RTRIM(bc.clmant))) AS CompanyCode ,
                        bc.clname AS CompanyName ,
                        bc.clname AS LegalName ,
                        bc.caddr1 + bc.caddr2 + bc.caddr3 + bc.caddr4 AS AddressName ,
                        'Uncoded' AS Address ,
                        bc.caddr1 AS AddressLine1 ,
                        bc.caddr2 AS AddressLine2 ,
                        bc.caddr3 AS AddressLine3 ,
                        bc.caddr4 AS AddressLine4 ,
                        'Uncoded' AS AddressLine5 ,
                        'ASIA' AS DomicileRegion ,
                        'ASIA' AS DomicileRegionName ,
                        'SINGA' AS DomicileCountry ,
                        'Singapore' AS DomicileCountryName ,
                        'Uncoded' AS DomicileState ,
                        'Uncoded' AS DomicileStateName ,
                        bc.postcd AS PostalCode ,
                        'Uncoded' AS Fortune500 ,
                        'Uncoded' AS NAIC ,
                        'Uncoded' AS MarketCapital ,
                        'Uncoded' AS AnnualRevenue ,
                        'Uncoded' AS DunnandBradstreetNumber ,
                        'Uncoded' AS PhoneNumber ,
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
                        'Y' AS ClaimantFlag ,
                        'N' AS CLM_AssuredFlag ,
                        'N' AS CLM_LossBrokerFlag ,
                        'Y' AS PayeeFlag ,
                        'N' AS SettlementFlag ,
                        'N' AS TransactionBrokerFlag ,
                        'N' AS TransactionInsurerFlag ,
                        'N' AS TransactionAssuredFlag ,
                        'N' AS SL_Licence_No ,
                        'N' AS SLA_Number ,
                        'Uncoded' AS TotRevenue ,
                        'N' AS ULCarrierFlag ,
                        'Uncoded' AS EMailAddress ,
                        'Uncoded' AS Zone ,
                        'N' AS DRBrokerType ,
                        'Uncoded' AS DRBrokerDesignation ,
                        'Uncoded' AS DRPartnerType ,
                        'Uncoded' AS DRNotForProfitFlag
                FROM    AW_SRC.premium_singapore.Clm110 bc
						INNER JOIN #CLMENTRY pac ON pac.claim = bc.claim
				
				UNION

				SELECT	DISTINCT
                        'PSG' + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                        + CONVERT(VARCHAR(10), LTRIM(RTRIM(bc.clmant))) AS CompanyCode ,
                        c.name1 AS CompanyName ,
                        c.name1 AS LegalName ,
                        c.addr1 + c.addr2 + c.addr3 + c.addr4 AS AddressName ,
                        'Uncoded' AS Address ,
                        c.addr1 AS AddressLine1 ,
                        c.addr2 AS AddressLine2 ,
                        c.addr3 AS AddressLine3 ,
                        c.addr4 AS AddressLine4 ,
                        'Uncoded' AS AddressLine5 ,
                        'ASIA' AS DomicileRegion ,
                        'ASIA' AS DomicileRegionName ,
                        'SINGA' AS DomicileCountry ,
                        'Singapore' AS DomicileCountryName ,
                        'Uncoded' AS DomicileState ,
                        'Uncoded' AS DomicileStateName ,
                        c.postcd AS PostalCode ,
                        'Uncoded' AS Fortune500 ,
                        'Uncoded' AS NAIC ,
                        'Uncoded' AS MarketCapital ,
                        'Uncoded' AS AnnualRevenue ,
                        'Uncoded' AS DunnandBradstreetNumber ,
                        'Uncoded' AS PhoneNumber ,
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
                        'Y' AS ClaimantFlag ,
                        'N' AS CLM_AssuredFlag ,
                        'N' AS CLM_LossBrokerFlag ,
                        'Y' AS PayeeFlag ,
                        'N' AS SettlementFlag ,
                        'N' AS TransactionBrokerFlag ,
                        'N' AS TransactionInsurerFlag ,
                        'N' AS TransactionAssuredFlag ,
                        'N' AS SL_Licence_No ,
                        'N' AS SLA_Number ,
                        'Uncoded' AS TotRevenue ,
                        'N' AS ULCarrierFlag ,
                        'Uncoded' AS EMailAddress ,
                        'Uncoded' AS Zone ,
                        'N' AS DRBrokerType ,
                        'Uncoded' AS DRBrokerDesignation ,
                        'Uncoded' AS DRPartnerType ,
                        'Uncoded' AS DRNotForProfitFlag
                FROM    
						AW_SRC.premium_singapore.clm100 c
						INNER JOIN #CLMENTRY pac ON pac.claim = c.claim
						JOIN AW_SRC.premium_singapore.Clm120 bc ON c.claim = bc.claim  
				WHERE 	c.claim in	('NSA1601209',
									'NSA1601210',
									'NSF1600066')
						) payee
				WHERE
						payee.CompanyCode NOT IN (SELECT  CompanyCode  FROM    EDW_Staging.dbo.STG_CBE_Company_Premium )

-------------------------Payee Singapore-------------------------
 
 
 MERGE EDW_Staging.dbo.STG_CBE_Company_Premium AS target
        USING
           (		 
           SELECT	DISTINCT
                    'PSG' + ISNULL(cl4.docno, '') + ISNULL(cl4.trnty1, '')
                    + ISNULL(LTRIM(RTRIM(CONVERT(VARCHAR(40), cl4.trndat, 112))),
                             '') AS PayeeCode ,
                    cl4.name ,
                    ISNULL(xm.fname, '') AS fname ,
                    ISNULL(xm.addr1, '') AS addr1 ,
                    ISNULL(xm.addr2, '') AS addr2 ,
                    ISNULL(xm.addr3, '') AS addr3 ,
                    ISNULL(xm.addr4, '') AS addr4 ,
                    ISNULL(xm.postcd, '') AS postcd ,
                    ISNULL(xm.reg, '') AS reg ,
                    ISNULL(xm.phone, '') AS phone ,
                    ISNULL(xm.fax, '') AS fax
           FROM     AW_SRC.premium_singapore.Clm200 cl4
					LEFT JOIN AW_SRC.premium_singapore.xmm600 xm ON cl4.acno = xm.acno
                    LEFT JOIN AW_SRC.premium_singapore.Clm130 cl3 ON cl3.docno = cl4.docno
                                                              AND cl3.trnty1 = cl4.trnty1
                                                              AND cl3.trndat = cl4.trndat
					INNER JOIN #CLMENTRY pac ON pac.claim = cl3.claim 
           UNION

           SELECT	DISTINCT
                    'PSG' + ISNULL(cl4.docno, '') + ISNULL(cl4.trnty1, '')
                    + ISNULL(LTRIM(RTRIM(CONVERT(VARCHAR(40), cl4.reldat, 112))),
                             '') AS PayeeCode ,
                    cl4.name ,
                    ISNULL(xm.fname, '') AS fname ,
                    ISNULL(xm.addr1, '') AS addr1 ,
                    ISNULL(xm.addr2, '') AS addr2 ,
                    ISNULL(xm.addr3, '') AS addr3 ,
                    ISNULL(xm.addr4, '') AS addr4 ,
                    ISNULL(xm.postcd, '') AS postcd ,
                    ISNULL(xm.reg, '') AS reg ,
                    ISNULL(xm.phone, '') AS phone ,
                    ISNULL(xm.fax, '') AS fax
           FROM     AW_SRC.premium_singapore.Clm200 cl4
					LEFT JOIN AW_SRC.premium_singapore.xmm600 xm ON cl4.acno = xm.acno
                    LEFT JOIN AW_SRC.premium_singapore.Clm130 cl3 ON cl3.docno = cl4.docno
                                                              AND cl3.trnty1 = cl4.trnty1
                                                              AND cl3.reldat = cl4.reldat
					INNER JOIN #CLMENTRY pac ON pac.claim = cl3.claim
            ) AS source
        ON ( target.CompanyCode =  source.PayeeCode)
        
		WHEN MATCHED THEN
            UPDATE SET
                    PayeeFlag = 'Y'
        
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
            VALUES ( source.PayeeCode,
                     source.fname + source.name ,
                     source.name ,
                     source.addr1 + source.addr2 + source.addr3 + source.addr4 ,
                     'Uncoded' ,
                     source.addr1 ,
                     source.addr2 ,
                     source.addr3 ,
                     source.addr4 ,
                     'Uncoded' ,
                     'ASIA' ,
                     'ASIA' ,
                     'SINGA' ,
                     'SINGAPORE' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.postcd ,
                     'Uncoded' ,
                     source.reg ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.phone ,
                     source.fax ,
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

-------------------------Broker Codes-------------------------
        MERGE EDW_Staging.dbo.STG_CBE_Company_Premium AS target
        USING
            ( SELECT DISTINCT
                        Agt.*,
						bt.Description AS brokertype
              FROM      AW_SRC.premium_singapore.xmm600 Agt
                        INNER JOIN AW_SRC.premium_singapore.uwm100 pol ON Agt.acno = pol.agent
						INNER JOIN #postacquisition_policy pa ON pa.policy = pol.policy AND pa.rencnt = pol.rencnt
						LEFT JOIN DM_DataStandard.dbo.DirectGD8Mapping bt ON bt.Broker_Type_Code = Agt.clicod COLLATE DATABASE_DEFAULT
            ) AS source
        ON ( target.CompanyCode = 'PSG' + source.acno )
        WHEN MATCHED THEN
            UPDATE SET
                    BrokerFlag = 'Y' ,
                    RSCBrokerFlag = 'Y' ,
                    TransactionBrokerFlag = 'Y' ,
                    OriginalBrokerFlag = 'Y' ,
					target.BrokerTypeCode = source.clicod ,
					target.BrokerType = source.brokertype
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
                     DRNotForProfitFlag,
					 BrokerTypeCode,
					 BrokerType
                   )
            VALUES ( 'PSG' + source.acno ,
                     source.fname + source.name ,
                     source.name ,
                     source.addr1 + source.addr2 + source.addr3 + source.addr4 ,
                     'Uncoded' ,
                     source.addr1 ,
                     source.addr2 ,
                     source.addr3 ,
                     source.addr4 ,
                     'Uncoded' ,
                     'ASIA' ,
                     'ASIA' ,
                     'SINGA' ,
                     'SINGAPORE' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.postcd ,
                     'Uncoded' ,
                     source.reg ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.phone ,
                     source.fax ,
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
                     'Uncoded' ,
					 source.clicod,
					 source.brokertype
                   );

-------------------------Participant Codes-------------------------

        MERGE EDW_Staging.dbo.STG_CBE_Company_Premium AS target
        USING
            ( SELECT	DISTINCT
                        pol.rico AS rico,Agt.name,Agt.fname,Agt.addr1,Agt.addr2,Agt.addr3,Agt.addr4,reg,Agt.postcd,Agt.phone,Agt.fax,Agt.email
              FROM      AW_SRC.premium_singapore.uwd200 pol 
						INNER JOIN #postacquisition_policy pa ON pa.policy = pol.policy AND pa.rencnt = pol.rencnt
						LEFT JOIN AW_SRC.premium_singapore.xmm600 Agt ON Agt.acno = pol.rico
			  WHERE 	(ISNULL(Agt.acno,'') != '' OR pol.rico = 'STAT')
						and pol.rico not in (select CompanyCode from DM_DataStandard.premium.ParticipantStatic)

			  UNION		
              
			  SELECT	DISTINCT
                        UPPER(pol.rico) AS rico,part.name,part.fname,part.addr1,part.addr2,part.addr3,part.addr4,part.reg,part.postcd,part.phone,part.fax,part.email
					
              FROM      AW_SRC.premium_singapore.clm301 pol 
						INNER JOIN AW_SRC.premium_singapore.clm100 c on c.claim = pol.claim
						INNER JOIN #postacquisition_policy pa ON pa.policy = c.policy AND pa.rencnt = c.rencnt
						INNER JOIN AW_SRC.premium_singapore.xmm600 part ON pol.rico = part.acno
						LEFT JOIN AW_SRC.premium_singapore.xmm025 tty ON tty.treaty = pol.rico
			  WHERE 	
						tty.treaty IS NULL

			  UNION
			  
			  -- Static list for participants not loaded above but are attached to a treaty
			  SELECT	DISTINCT
                        UPPER(CompanyCode) ,CompanyName,'' AS LegalName,AddressLine1,AddressLine2,AddressLine3,AddressLine4,NAIC,PostalCode,PhoneNumber,FaxNumber,EMailAddress
              FROM      DM_DataStandard.premium.ParticipantStatic p
						INNER JOIN dm_datastandard.premium.treatyparticipantmapStatic tp on tp.Participantcode = 'PSG'+ CompanyCode
			  where		source_key=5

            ) AS source
        ON ( target.CompanyCode = 'PSG' + source.rico )
        WHEN MATCHED THEN
            UPDATE SET
                    target.ParticipantFlag = 'Y' 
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
            VALUES ( 'PSG' + source.rico ,
                     CASE	WHEN source.rico = 'STAT' THEN 'Singapore Statutory RI' 
							ELSE ISNULL(SOURCE.fname + SOURCE.NAME,'Uncoded') END ,
                     ISNULL(source.name,'Uncoded') ,
                     ISNULL(source.addr1 + source.addr2 + source.addr3 + source.addr4,'Uncoded') ,
                     'Uncoded' ,
                     ISNULL(source.addr1,'Uncoded') ,
                     ISNULL(source.addr2,'Uncoded') ,
                     ISNULL(source.addr3,'Uncoded') ,
                     ISNULL(source.addr4,'Uncoded') ,
                     'Uncoded' ,
                     'ASIA' ,
                     'ASIA' ,
                     'SINGA' ,
                     'SINGAPORE' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     ISNULL(source.postcd,'Uncoded') ,
                     'Uncoded' ,
                     ISNULL(CAST(source.reg AS VARCHAR(10)),'Uncoded') ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     ISNULL(source.phone,'Uncoded') ,
                     ISNULL(source.fax,'Uncoded') ,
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


-------------------------Assured Singapore-------------------------
        MERGE EDW_Staging.dbo.STG_CBE_Company_Premium AS target
        USING
            ( 
			SELECT DISTINCT a.acno + '_' + a.name AS acno,a.name,a.addr1,a.addr2,a.addr3,a.addr4,a.postcd,a.reg,a.phone,a.fax FROM 
			(SELECT RTRIM(LTRIM(p.insref)) AS acno ,
                    RTRIM(LTRIM(p.name1)) AS name ,
					i.addr1,
					i.addr2,
					i.addr3,
					i.addr4,
					i.postcd,
					i.reg,
					i.phone,
					i.fax,
					p.trndat,
					RANK() OVER ( PARTITION BY p.policy, p.rencnt ORDER BY p.endcnt DESC ) AS is_current
            FROM    AW_SRC.premium_singapore.uwm100 p
					INNER JOIN #postacquisition_policy pa ON pa.policy = p.policy AND pa.rencnt = p.rencnt
                    LEFT JOIN AW_SRC.premium_singapore.xmm600 i ON i.acno = p.insref
            WHERE   p.branch = 'SB'
					AND (p.releas = 1 OR (p.releas= 0 AND p.endcnt=0))
					) a 
			WHERE	a.is_current = 1
					AND ISNULL(a.acno,'') != ''
			) AS source
        ON ( target.CompanyCode = 'PSG' + source.acno )
        WHEN MATCHED THEN
            UPDATE SET
                    target.AssuredFlag = 'Y' ,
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
            VALUES ( 'PSG' + source.acno ,
                     source.name ,
                     source.name ,
                     source.addr1 + source.addr2 + source.addr3 + source.addr4 ,
                     'Uncoded' ,
                     source.addr1 ,
                     source.addr2 ,
                     source.addr3 ,
                     source.addr4 ,
                     'Uncoded' ,
                     'ASIA' ,
                     'ASIA' ,
                     'SINGA' ,
                     'SINGAPORE' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.postcd ,
                     'Uncoded' ,
                     source.reg ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.phone ,
                     source.fax ,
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

		IF NOT EXISTS (SELECT 1 FROM EDW_Staging.dbo.STG_CBE_Company_Premium WHERE CompanyCode = 'PA_ALL_01')
			INSERT INTO EDW_Staging.dbo.STG_CBE_Company_Premium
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
            VALUES ( 'PA_ALL_01',
                     'Allianz Import' ,
                     'Allianz Import' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
					 'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'ASIA' ,
                     'ASIA' ,
                     'SINGA' ,
                     'SINGAPORE' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'N' ,
                     'Y' ,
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
-------------------------Cedant Singapore-------------------------
        MERGE EDW_Staging.dbo.STG_CBE_Company_Premium AS target
        USING
            ( SELECT DISTINCT
                        ced.*
              FROM      AW_SRC.premium_singapore.xmm600 ced
                        INNER JOIN AW_SRC.premium_singapore.uwm100 pol ON ced.acno = pol.cedco
						INNER JOIN #postacquisition_policy pa ON pa.policy =pol.policy AND pa.rencnt = pol.rencnt
            ) AS source
        ON ( target.CompanyCode = 'PSG' + source.acno )
        WHEN MATCHED THEN
            UPDATE SET
                    ReassuredFlag = 'Y' ,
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
            VALUES ( 'PSG' + source.acno ,
                     source.fname + source.name ,
                     source.name ,
                     source.addr1 + source.addr2 + source.addr3 + source.addr4 ,
                     'Uncoded' ,
                     source.addr1 ,
                     source.addr2 ,
                     source.addr3 ,
                     source.addr4 ,
                     'Uncoded' ,
                     'ASIA' ,
                     'ASIA' ,
                     'SINGA' ,
                     'SINGAPORE' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.postcd ,
                     'Uncoded' ,
                     source.reg ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
            source.phone ,
                     source.fax ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'Y' ,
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

--2.Stage Labuan Company Codes--

-------------------------Payee Codes-------------------------
				INSERT  INTO EDW_Staging.dbo.STG_CBE_Company_Premium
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
                SELECT DISTINCT
                        'PLB' + CONVERT(VARCHAR(50), LTRIM(RTRIM(bc.claim)))
                        + CONVERT(VARCHAR(10), LTRIM(RTRIM(bc.clmant))) AS CompanyCode ,
                        bc.clname AS CompanyName ,
                        bc.clname AS LegalName ,
                        bc.caddr1 + bc.caddr2 + bc.caddr3 + bc.caddr4 AS AddressName ,
                        'Uncoded' AS Address ,
                        bc.caddr1 AS AddressLine1 ,
                        bc.caddr2 AS AddressLine2 ,
                        bc.caddr3 AS AddressLine3 ,
                        bc.caddr4 AS AddressLine4 ,
                        'Uncoded' AS AddressLine5 ,
                        'ASIA' AS DomicileRegion ,
                        'ASIA' AS DomicileRegionName ,
                        'MALAY' AS DomicileCountry ,
                        'MALAYSIA' AS DomicileCountryName ,
                        'Uncoded' AS DomicileState ,
                        'Uncoded' AS DomicileStateName ,
                        bc.postcd AS PostalCode ,
                        'Uncoded' AS Fortune500 ,
                        'Uncoded' AS NAIC ,
                        'Uncoded' AS MarketCapital ,
                        'Uncoded' AS AnnualRevenue ,
                        'Uncoded' AS DunnandBradstreetNumber ,
                        'Uncoded' AS PhoneNumber ,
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
                        'Y' AS ClaimantFlag ,
                        'N' AS CLM_AssuredFlag ,
                        'N' AS CLM_LossBrokerFlag ,
                        'Y' AS PayeeFlag ,
                        'N' AS SettlementFlag ,
                        'N' AS TransactionBrokerFlag ,
                        'N' AS TransactionInsurerFlag ,
                        'N' AS TransactionAssuredFlag ,
                        'N' AS SL_Licence_No ,
                        'N' AS SLA_Number ,
                        'Uncoded' AS TotRevenue ,
                        'N' AS ULCarrierFlag ,
                        'Uncoded' AS EMailAddress ,
                        'Uncoded' AS Zone ,
                        'N' AS DRBrokerType ,
                        'Uncoded' AS DRBrokerDesignation ,
                        'Uncoded' AS DRPartnerType ,
                        'Uncoded' AS DRNotForProfitFlag
                FROM    AW_SRC.premium_labuan.clm110 bc
                WHERE   'PLB' + CONVERT(VARCHAR(50), LTRIM(RTRIM(bc.claim)))
                        + CONVERT(VARCHAR(10), LTRIM(RTRIM(bc.clmant))) NOT IN (
                        SELECT  CompanyCode
                        FROM    EDW_Staging.dbo.STG_CBE_Company_Premium )


		MERGE EDW_Staging.dbo.STG_CBE_Company_Premium AS target
        USING
          (
           SELECT DISTINCT
                    'PLB' + ISNULL(cl4.docno, '') + ISNULL(cl4.trnty1, '')
                    + ISNULL(LTRIM(RTRIM(CONVERT(VARCHAR(40), cl4.trndat, 112))),
                             '') AS PayeeCode ,
                    cl4.name ,
                    ISNULL(xm.fname, '') AS fname ,
                    ISNULL(xm.addr1, '') AS addr1 ,
                    ISNULL(xm.addr2, '') AS addr2 ,
                    ISNULL(xm.addr3, '') AS addr3 ,
                    ISNULL(xm.addr4, '') AS addr4 ,
                    ISNULL(xm.postcd, '') AS postcd ,
                    ISNULL(xm.reg, '') AS reg ,
                    ISNULL(xm.phone, '') AS phone ,
                    ISNULL(xm.fax, '') AS fax
           FROM     AW_SRC.premium_labuan.clm200 cl4
                    LEFT JOIN AW_SRC.premium_labuan.xmm600 xm ON cl4.acno = xm.acno
                    LEFT JOIN AW_SRC.premium_labuan.clm130 cl3 ON cl3.docno = cl4.docno
                                                              AND cl3.trnty1 = cl4.trnty1
                                                              AND cl3.trndat = cl4.trndat
           UNION
           SELECT DISTINCT
                    'PLB' + ISNULL(cl4.docno, '') + ISNULL(cl4.trnty1, '')
                    + ISNULL(LTRIM(RTRIM(CONVERT(VARCHAR(40), cl4.reldat, 112))),
                             '') AS PayeeCode ,
                    cl4.name ,
                    ISNULL(xm.fname, '') AS fname ,
                    ISNULL(xm.addr1, '') AS addr1 ,
                    ISNULL(xm.addr2, '') AS addr2 ,
                    ISNULL(xm.addr3, '') AS addr3 ,
                    ISNULL(xm.addr4, '') AS addr4 ,
                    ISNULL(xm.postcd, '') AS postcd ,
                    ISNULL(xm.reg, '') AS reg ,
                    ISNULL(xm.phone, '') AS phone ,
                    ISNULL(xm.fax, '') AS fax
           FROM     AW_SRC.premium_labuan.clm200 cl4
                    LEFT JOIN AW_SRC.premium_labuan.xmm600 xm ON cl4.acno = xm.acno
                    LEFT JOIN AW_SRC.premium_labuan.clm130 cl3 ON cl3.docno = cl4.docno
                                                              AND cl3.trnty1 = cl4.trnty1
                                                              AND cl3.reldat = cl4.reldat

            ) AS source
        ON ( target.CompanyCode =  source.PayeeCode)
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
            VALUES ( source.Payeecode ,
                     source.fname + source.name ,
                     source.name ,
                     source.addr1 + source.addr2 + source.addr3 + source.addr4 ,
                     'Uncoded' ,
                     source.addr1 ,
                     source.addr2 ,
                     source.addr3 ,
                     source.addr4 ,
                     'Uncoded' ,
                     'ASIA' ,
                     'ASIA' ,
                     'MALAY' ,
                     'MALAYSIA' ,
                     'Uncoded' ,
                'Uncoded' ,
                     source.postcd ,
                     'Uncoded' ,
                     source.reg ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.phone ,
                     source.fax ,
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

-------------------------Broker Codes-------------------------
        MERGE EDW_Staging.dbo.STG_CBE_Company_Premium AS target
        USING
            ( SELECT DISTINCT
                        Agt.*,
						bt.Description AS brokertype,aw_c.CodeValue,CASE
																		   WHEN CHARINDEX('LABUAN', Agt.addr4) > 0 THEN 'LABUAN'
																		   WHEN CHARINDEX('LABUAN', Agt.addr3) > 0 THEN 'LABUAN'
																		   ELSE aw_C.Description            
																	   END AS brkr_cntry
              FROM      AW_SRC.premium_labuan.xmm600 Agt
                        INNER JOIN AW_SRC.premium_labuan.uwm100 pol ON Agt.acno = pol.agent
						LEFT JOIN DM_DataStandard.dbo.DirectGD8Mapping bt ON bt.Broker_Type_Code = Agt.clicod COLLATE DATABASE_DEFAULT
						LEFT JOIN AW_SRC.premium_singapore.xmm011 AS x2 ON x2.cntry = agt.cntry
                        LEFT JOIN DM_DataStandard.premium.CountryMap AS cm ON cm.PremiumCountryCode = x2.cntry
                        LEFT JOIN DM_DataStandard.dbo.Country AS aw_c ON aw_c.CodeValue = cm.CountryCode
            ) AS source
        ON ( target.CompanyCode = 'PLB' + source.acno )
        WHEN MATCHED THEN
            UPDATE SET
                    BrokerFlag = 'Y' ,
                    RSCBrokerFlag = 'Y' ,
                    TransactionBrokerFlag = 'Y' ,
                    OriginalBrokerFlag = 'Y' ,
					target.BrokerTypeCode = source.clicod ,
					target.BrokerType = target.BrokerType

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
                     DRNotForProfitFlag ,
					 BrokerTypeCode ,
					 BrokerType
                   )
            VALUES ( 'PLB' + source.acno ,
                     source.fname + source.name ,
                     source.name ,
                     source.addr1 + source.addr2 + source.addr3 + source.addr4 ,
                     'Uncoded' ,
                     source.addr1 ,
                     source.addr2 ,
                     source.addr3 ,
                     source.addr4 ,
                     'Uncoded' ,
                     'ASIA' ,
                     'ASIA' ,
                     ISNULL(source.CodeValue,'MALAY') ,
                     ISNULL(source.brkr_cntry,'MALAYSIA') ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.postcd ,
                     'Uncoded' ,
                     source.reg ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.phone ,
                     source.fax ,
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
                     'Uncoded' ,
					 source.clicod ,
					 source.brokertype
                   );

-------------------------Participant Codes-------------------------
        MERGE EDW_Staging.dbo.STG_CBE_Company_Premium AS target
        USING
            ( SELECT	DISTINCT
                        pol.rico AS rico,Agt.name,Agt.fname,Agt.addr1,Agt.addr2,Agt.addr3,Agt.addr4,reg,Agt.postcd,Agt.phone,Agt.fax,Agt.email
              FROM      AW_SRC.premium_labuan.uwd200 pol 
						LEFT JOIN AW_SRC.premium_labuan.xmm600 Agt ON Agt.acno = pol.rico
			  WHERE 	(ISNULL(Agt.acno,'') != '' OR pol.rico = 'STAT')
						and pol.rico not in (select CompanyCode from DM_DataStandard.premium.ParticipantStatic)
			  UNION		
              
			  SELECT	DISTINCT
                        UPPER(pol.rico) AS rico,part.name,part.fname,part.addr1,part.addr2,part.addr3,part.addr4,part.reg,part.postcd,part.phone,part.fax,part.email
					
              FROM      AW_SRC.premium_labuan.clm301 pol 
						INNER JOIN AW_SRC.premium_labuan.xmm600 part ON pol.rico = part.acno
						LEFT JOIN AW_SRC.premium_labuan.xmm025 tty ON tty.treaty = pol.rico
			  WHERE 	
						tty.treaty IS NULL
			  UNION
			  -- Static list for participants not loaded above but are attached to a treaty

			  SELECT	DISTINCT
                        UPPER(CompanyCode) ,CompanyName,'' AS LegalName,AddressLine1,AddressLine2,AddressLine3,AddressLine4,NAIC,PostalCode,PhoneNumber,FaxNumber,EMailAddress
              FROM      DM_DataStandard.premium.ParticipantStatic p
						INNER JOIN dm_datastandard.premium.treatyparticipantmapStatic tp on tp.Participantcode = 'PLB'+ CompanyCode
			  where		source_key=6
			 ) AS source
        ON ( target.CompanyCode = 'PLB' + source.rico )
        WHEN MATCHED THEN
            UPDATE SET
                    target.ParticipantFlag = 'Y' 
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
            VALUES ( 'PLB' + source.rico ,
                     ISNULL(SOURCE.fname + SOURCE.NAME,'Uncoded') ,
                     ISNULL(source.name,'Uncoded') ,
                     ISNULL(source.addr1 + source.addr2 + source.addr3 + source.addr4,'Uncoded') ,
                     'Uncoded' ,
                     ISNULL(source.addr1,'Uncoded') ,
                     ISNULL(source.addr2,'Uncoded') ,
                     ISNULL(source.addr3,'Uncoded') ,
                     ISNULL(source.addr4,'Uncoded') ,
                     'Uncoded' ,
                     'ASIA' ,
                     'ASIA' ,
                     'MALAY' ,
                     'MALAYSIA' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     ISNULL(source.postcd,'Uncoded') ,
                     'Uncoded' ,
                     ISNULL(CAST(source.reg AS VARCHAR(10)),'Uncoded') ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     ISNULL(source.phone,'Uncoded') ,
                     ISNULL(source.fax,'Uncoded') ,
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
				   
-------------------------Assured Codes-------------------------
        MERGE EDW_Staging.dbo.STG_CBE_Company_Premium AS target
        USING
            ( 
			SELECT DISTINCT a.acno + '_' + a.name AS acno,a.name,a.addr1,a.addr2,a.addr3,a.addr4,a.postcd,a.reg,a.phone,a.fax FROM 
			(SELECT RTRIM(LTRIM(p.insref)) AS acno ,
                    RTRIM(LTRIM(p.name1)) AS name ,
					i.addr1,
					i.addr2,
					i.addr3,
					i.addr4,
					i.postcd,
					i.reg,
					i.phone,
					i.fax,
					p.trndat,
					RANK() OVER ( PARTITION BY p.policy, p.rencnt ORDER BY p.endcnt DESC ) AS is_current
            FROM    AW_SRC.premium_labuan.uwm100 p
                    LEFT JOIN AW_SRC.premium_labuan.xmm600 i ON i.acno = p.insref
            WHERE   p.branch = 'LB'
					AND (p.releas = 1 OR (p.releas= 0 AND p.endcnt=0) )
					) a 
			WHERE	a.is_current = 1
					AND ISNULL(a.acno,'') != ''

            ) AS source
        ON ( target.CompanyCode = 'PLB' + source.acno )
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
            VALUES ( 'PLB' + source.acno ,
                     source.name ,
                     source.name ,
                     source.addr1 + source.addr2 + source.addr3 + source.addr4 ,
                     'Uncoded' ,
                     source.addr1 ,
                     source.addr2 ,
                     source.addr3 ,
                     source.addr4 ,
                     'Uncoded' ,
                     'ASIA' ,
                     'ASIA' ,
                     'MALAY' ,
                     'MALAYSIA' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.postcd ,
                     'Uncoded' ,
                     source.reg ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.phone ,
                     source.fax ,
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

-------------------------Cedant/Reassured Codes-------------------------
        MERGE EDW_Staging.dbo.STG_CBE_Company_Premium AS target
        USING
            ( SELECT DISTINCT
                        ced.*
              FROM      AW_SRC.premium_labuan.xmm600 ced
                        INNER JOIN AW_SRC.premium_labuan.uwm100 pol ON ced.acno = pol.cedco
            ) AS source
        ON ( target.CompanyCode = 'PLB' + source.acno )
        WHEN MATCHED THEN
            UPDATE SET
                    ReassuredFlag = 'Y' ,
                    TransactionAssuredFlag = 'Y'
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
            VALUES ( 'PLB' + source.acno ,
                     source.fname + source.name ,
                     source.name ,
                     source.addr1 + source.addr2 + source.addr3 + source.addr4 ,
                     'Uncoded' ,
                     source.addr1 ,
                     source.addr2 ,
                     source.addr3 ,
                     source.addr4 ,
                     'Uncoded' ,
                     'ASIA' ,
                     'ASIA' ,
                     'MALAY' ,
                     'MALAYSIA' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.postcd ,
                     'Uncoded' ,
                     source.reg ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     source.phone ,
                     source.fax ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'Uncoded' ,
                     'N' ,
                     'Y' ,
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
		
		--Overrite exception ML Brokers
		--as per Finance requests
		UPDATE EDW_Staging.dbo.STG_CBE_Company_Premium
		SET		BrokerTypeCode = 'ML',
				BrokerType = 'Manulife'
		WHERE	BrokerFlag = 'Y'
				AND CompanyCode IN ('PSGC999SDF','PSGC999SD8',
								'PLBC999SDF','PLBC999SD8');

        UPDATE EDW_Staging.dbo.STG_CBE_Company_Premium
		SET Address = AddressName;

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
​
		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 
​
    END TRY
​
    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;
​
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
​
        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';
​
		/*Update etl_controller:*/
​
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */
​
        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';
​
		/*Raise error to SQL Agent*/
​
        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();
​
        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );
​
    END CATCH;	

