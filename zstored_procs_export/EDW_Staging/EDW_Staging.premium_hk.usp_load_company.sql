-- Database: EDW_Staging
-- Schema: premium_hk
-- Procedure: usp_load_company


CREATE PROCEDURE premium_hk.usp_load_company
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY


   TRUNCATE TABLE EDW_Staging.premium_hk.company;
    BEGIN TRANSACTION;
	
-------------------------Payee Codes and Claimant Codes-------------------------  
        INSERT  INTO EDW_Staging.premium_hk.company  ( CompanyCode ,  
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
                  SICCode ,                    Ticker ,  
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
                        'PHK' + CONVERT(VARCHAR(50), LTRIM(RTRIM(bc.claim)))  
                        + CONVERT(VARCHAR(10), LTRIM(RTRIM(bc.clmant))) AS CompanyCode ,  
                     COALESCE (NULLIF(bc.clname,''),'Uncoded') AS CompanyName ,  
                     COALESCE (NULLIF(bc.clname,''),'Uncoded') AS LegalName ,  
					 COALESCE(NULLIF(LTRIM(RTRIM((ISNULL(bc.caddr1,'') + ISNULL(bc.caddr2,'') + ISNULL(bc.caddr3,'') + ISNULL(bc.caddr4,'')))), ''), 'Uncoded') AS AddressName ,  
                         'Uncoded' AS Address ,  
					 COALESCE (NULLIF(bc.caddr1,''),'Uncoded') AS AddressLine1 ,   
                     COALESCE (NULLIF(bc.caddr2,''),'Uncoded') AS AddressLine2 ,  
                     COALESCE (NULLIF(bc.caddr3,''),'Uncoded') AS AddressLine3 ,  
                     COALESCE (NULLIF(bc.caddr4,''),'Uncoded') AS AddressLine4 ,  
                        'Uncoded' AS AddressLine5 ,  
                        'ASIA' AS DomicileRegion ,  
                        'ASIA' AS DomicileRegionName ,  
                        'HKONG' AS DomicileCountry ,  
                        'HONG KONG' AS DomicileCountryName ,  
                        'Uncoded' AS DomicileState ,  
                        'Uncoded' AS DomicileStateName ,  
						COALESCE (NULLIF (bc.postcd, ''), 'Uncoded') AS PostalCode ,  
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
                FROM    AW_SRC.premium_hongkong.Clm110_delta AS bc  
                WHERE EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm100_delta AS c2 
							  INNER JOIN EDW_Staging.premium_hk.policy_postacquisition pa ON pa.policy = c2.policy AND pa.rencnt = c2.rencnt
							  WHERE c2.claim =bc.claim
							  AND c2.archived= 0
							  )
				AND bc.archived= 0
				AND  NOT EXISTS (SELECT 1 FROM  EDW_Staging.premium_hk.company compdest WHERE compdest.CompanyCode = 'PHK' + CONVERT(VARCHAR(50), LTRIM(RTRIM(bc.claim)))+ CONVERT(VARCHAR(10), LTRIM(RTRIM(bc.clmant))));  
  
       SET @vn_rows_processed = @vn_rows_processed+@@ROWCOUNT

      INSERT  INTO EDW_Staging.premium_hk.company  ( CompanyCode ,  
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
                  SICCode ,                    Ticker ,  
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
                        'PHK' + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))  
                        + CONVERT(VARCHAR(10), LTRIM(RTRIM(bc.clmant))) AS CompanyCode ,  
                     COALESCE (NULLIF(c.name1,''),'Uncoded') AS CompanyName , 
                     COALESCE (NULLIF(c.name1,''),'Uncoded') AS LegalName ,  
					 COALESCE(NULLIF(LTRIM(RTRIM((ISNULL(c.addr1,'') + ISNULL(c.addr2,'') + ISNULL(c.addr3,'') + ISNULL(c.addr4,'')))), ''), 'Uncoded') AS AddressName ,  
					'Uncoded' AS Address ,  
                     COALESCE (NULLIF(c.addr1,''),'Uncoded') AS AddressLine1 ,   
                     COALESCE (NULLIF(c.addr2,''),'Uncoded') AS AddressLine2 ,  
                     COALESCE (NULLIF(c.addr3,''),'Uncoded') AS AddressLine3 ,  
                     COALESCE (NULLIF(c.addr4,''),'Uncoded') AS AddressLine4 ,  
                        'Uncoded' AS AddressLine5 ,  
                        'ASIA' AS DomicileRegion ,  
                        'ASIA' AS DomicileRegionName ,  
                        'HKONG' AS DomicileCountry ,  
                        'HONG KONG' AS DomicileCountryName ,  
                        'Uncoded' AS DomicileState ,  
                        'Uncoded' AS DomicileStateName ,  
                        coalesce (nullif (c.postcd, ''), 'Uncoded')AS PostalCode ,  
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
      AW_SRC.premium_hongkong.clm100_delta c  
      INNER JOIN AW_SRC.premium_hongkong.Clm120_delta bc ON c.claim = bc.claim    
	  WHERE EXISTS (SELECT 1 FROM EDW_Staging.premium_hk.policy_postacquisition pa WHERE pa.policy = c.policy AND pa.rencnt = c.rencnt)
	  AND c.archived = 0
	  AND bc.archived = 0
      AND NOT EXISTS (SELECT 1 FROM     EDW_Staging.premium_hk.company compdest WHERE compdest.CompanyCode =  'PHK' + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))+ CONVERT(VARCHAR(10), LTRIM(RTRIM(bc.clmant))))  
  
  
       SET @vn_rows_processed = @vn_rows_processed+@@ROWCOUNT
    
---- Payee Hongkong  
  
  
 MERGE EDW_Staging.premium_hk.company AS target  
        USING  
           (     
           SELECT DISTINCT  
                    'PHK' + ISNULL(cl4.docno, '') + ISNULL(cl4.trnty1, '')  
                    + ISNULL(LTRIM(RTRIM(CONVERT(VARCHAR(40), cl4.trndat, 112))),  
                             '') + ISNULL(dept,'') AS PayeeCode ,  
                    ISNULL(cl4.name,'') AS name ,  
                    ISNULL(xm.fname, '') AS fname ,  
                    xm.addr1 AS addr1 ,  
                    xm.addr2 AS addr2 ,  
                    xm.addr3 AS addr3 ,  
                    xm.addr4 AS addr4 ,  
                    xm.postcd AS postcd ,  
                    xm.regagt AS reg ,  
                    xm.phone AS phone ,  
                    xm.fax AS fax  
           FROM     AW_SRC.premium_hongkong.Clm200_delta cl4  
                    LEFT JOIN AW_SRC.premium_hongkong.xmm600_delta xm ON cl4.acno = xm.acno  AND xm.archived= 0
                    LEFT JOIN AW_SRC.premium_hongkong.Clm130_delta cl3 ON cl3.docno = cl4.docno  
                                                              AND cl3.trnty1 = cl4.trnty1  AND cl3.archived= 0
                    WHERE EXISTS(SELECT 1 FROM AW_SRC.premium_hongkong.clm100_delta AS c2 
							  INNER JOIN EDW_Staging.premium_hk.policy_postacquisition pa ON pa.policy = c2.policy AND pa.rencnt = c2.rencnt
							  WHERE c2.claim =cl3.claim
							  AND c2.archived= 0
							    )
					AND cl4.archived= 0
				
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
                      COALESCE (NULLIF((source.fname + source.name),''),'Uncoded') , 
                     source.name ,  
					 COALESCE(NULLIF(LTRIM(RTRIM((ISNULL(source.addr1,'') + ISNULL(source.addr2,'') + ISNULL(source.addr3,'') + ISNULL(source.addr4,'')))), ''), 'Uncoded'),  
					 'Uncoded' ,  
					 COALESCE (NULLIF(source.addr1,''),'Uncoded') ,   
                     COALESCE (NULLIF(source.addr2,''),'Uncoded') ,  
                     COALESCE (NULLIF(source.addr3,''),'Uncoded') ,  
                     COALESCE (NULLIF(source.addr4,''),'Uncoded') ,  
                     'Uncoded' ,  
                     'ASIA' ,  
                     'ASIA' ,  
                     'HKONG' ,  
                     'HONG KONG' ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     COALESCE (NULLIF(source.postcd ,''),'Uncoded') ,  
                     'Uncoded' ,  
                     COALESCE (NULLIF(source.reg ,''),'Uncoded') ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     COALESCE (NULLIF(source.phone,''),'Uncoded') ,  
                     COALESCE (NULLIF(source.fax ,''),'Uncoded') ,  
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
                     'Uncoded' ,                       'Uncoded' ,  
                     'N' ,  
                    'Uncoded' ,  
                     'Uncoded' ,  
                     'N' ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     'Uncoded'  
                   );  
          SET @vn_rows_processed = @vn_rows_processed+@@ROWCOUNT

 -------------------------Broker Codes-------------------------  
     --Agent Hongkong  
        MERGE EDW_Staging.premium_hk.company AS target  
        USING  
            ( SELECT DISTINCT  
                        Agt.acno,ISNULL(Agt.fname,'') AS fname,ISNULL(Agt.name,'') AS name,Agt.addr1,Agt.addr2,Agt.addr3,Agt.addr4,Agt.postcd,Agt.phone,Agt.regagt,Agt.fax,agt.anlyc5,bt.Description AS brokertype
              FROM      AW_SRC.premium_hongkong.xmm600_delta AS Agt  
			           LEFT JOIN DM_DataStandard.dbo.DirectGD8Mapping bt ON bt.Broker_Type_Code = Agt.anlyc5 COLLATE DATABASE_DEFAULT
                        WHERE EXISTS (SELECT 1 FROM EDW_Staging.premium_hk.policy_postacquisition pa WHERE pa.agent = agt.acno   )
						AND Agt.archived= 0
						
            ) AS source  
        ON ( target.CompanyCode = 'PHK' + source.acno )  
        WHEN MATCHED THEN  
            UPDATE SET  
                    BrokerFlag = 'Y' ,  
                    RSCBrokerFlag = 'Y' ,  
                    TransactionBrokerFlag = 'Y' ,  
                    OriginalBrokerFlag = 'Y'  ,
					target.BrokerTypeCode = source.anlyc5 ,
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
                     DRNotForProfitFlag  ,
					 BrokerTypeCode,
					 BrokerType
                   )  
            VALUES ( 'PHK' + source.acno ,  
                      COALESCE (NULLIF((source.fname + source.name),''),'Uncoded') , 
                     source.name ,  
               		 COALESCE(NULLIF(LTRIM(RTRIM((ISNULL(source.addr1,'') + ISNULL(source.addr2,'') + ISNULL(source.addr3,'') + ISNULL(source.addr4,'')))), ''), 'Uncoded'),  
                     'Uncoded' ,  
                     COALESCE (NULLIF(source.addr1, ''), 'Uncoded'),    
                     COALESCE (NULLIF(source.addr2, ''), 'Uncoded'),    
                     COALESCE (NULLIF(source.addr3, ''), 'Uncoded'),    
                     COALESCE (NULLIF(source.addr4, ''), 'Uncoded'),     
                     'Uncoded' ,  
                     'ASIA' ,  
                     'ASIA' ,  
                     'HKONG' ,  
                     'HONG KONG' ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     coalesce (nullif (source.postcd, ''), 'Uncoded'),    
                     'Uncoded' ,  
                     COALESCE (NULLIF(source.regagt,''),'Uncoded') ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     COALESCE (NULLIF(source.phone,''),'Uncoded') ,  
                     COALESCE (NULLIF(source.fax ,''),'Uncoded') ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     'Y' ,  
                     'N' ,  
                     'N' ,  
                     'Y' ,  --FIX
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
                     'Uncoded'  ,
					 source.anlyc5,
					 source.brokertype 
                   );  
      SET @vn_rows_processed = @vn_rows_processed+@@ROWCOUNT

--Insured Hongkong  

        MERGE EDW_Staging.premium_hk.company AS target  
        USING  
            (   SELECT DISTINCT RTRIM(LTRIM(ISNULL(p.insref,'')))+'_' + RTRIM(LTRIM(ISNULL(p.name1,''))) AS acno ,  
              RTRIM(LTRIM(p.name1)) AS name ,  
			 i.addr1,  
			 i.addr2,  
			 i.addr3,  
			 i.addr4,  
			 i.postcd,  
			 i.regagt,  
			 i.phone,  
			 i.fax
	 FROM  EDW_Staging.premium_hk.policy_postacquisition p       
	 LEFT JOIN AW_SRC.premium_hongkong.xmm600_delta i ON i.acno = p.insref  AND i.archived = 0
     WHERE --p.policy NOT IN( 'SDPHG15016734T')
	   ( (RTRIM(LTRIM(p.insref)) != '' OR RTRIM(LTRIM(p.name1))!= '') ) 
	 --AND (ISNULL(a.acno,'') != '' OR ISNULL(a.name,'') != '')  
       ) AS source  
        ON ( target.CompanyCode = 'PHK' + source.acno )  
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
            VALUES ( 'PHK' + source.acno ,  
                     ISNULL(source.name,'Uncoded') ,  
                     source.name ,  
                     COALESCE(NULLIF(LTRIM(RTRIM((ISNULL(source.addr1,'') + ISNULL(source.addr2,'') + ISNULL(source.addr3,'') + ISNULL(source.addr4,'')))), ''), 'Uncoded'),  
                     'Uncoded',  
                     COALESCE (NULLIF(source.addr1, ''), 'Uncoded'),    
                     COALESCE (NULLIF(source.addr2, ''), 'Uncoded'),    
                     COALESCE (NULLIF(source.addr3, ''), 'Uncoded'),    
                     COALESCE (NULLIF(source.addr4, ''), 'Uncoded'),  
                     'Uncoded' ,  
                     'ASIA' ,  
                     'ASIA' ,  
                     'HKONG' ,  
                     'HONG KONG' ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     coalesce (nullif (source.postcd, ''), 'Uncoded'),  
                     'Uncoded' ,  
                    COALESCE (NULLIF(source.regagt,''),'Uncoded') ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     COALESCE (NULLIF(source.phone,''),'Uncoded') ,  
                     COALESCE (NULLIF(source.fax ,''),'Uncoded') ,  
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
         SET @vn_rows_processed = @vn_rows_processed+@@ROWCOUNT
--Cedant Hongkong  
        MERGE EDW_Staging.premium_hk.company AS target  
        USING  
            ( SELECT DISTINCT ced.acno,ISNULL(ced.fname,'')AS fname,ISNULL(ced.name,'')AS name,ced.addr1,ced.addr2,ced.addr3,ced.addr4,ced.phone,ced.regagt,ced.fax,ced.postcd
              FROM      AW_SRC.premium_hongkong.xmm600_delta ced  
			  WHERE EXISTS (SELECT 1 FROM EDW_Staging.premium_hk.policy_postacquisition pa WHERE pa.cedco = ced.acno   ) 
			  AND ced.archived= 0
                       
            ) AS source  
        ON ( target.CompanyCode = 'PHK' + source.acno )  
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
            VALUES ( 'PHK' + source.acno ,  
                     COALESCE (NULLIF((source.fname + source.name),''),'Uncoded') , 
                     source.name ,  
                     COALESCE(NULLIF(LTRIM(RTRIM((ISNULL(source.addr1,'') + ISNULL(source.addr2,'') + ISNULL(source.addr3,'') + ISNULL(source.addr4,'')))), ''), 'Uncoded'),  
                     'Uncoded' ,  
                      COALESCE (NULLIF(source.addr1, ''), 'Uncoded'),    
                     COALESCE (NULLIF(source.addr2, ''), 'Uncoded'),    
                     COALESCE (NULLIF(source.addr3, ''), 'Uncoded'),    
                     COALESCE (NULLIF(source.addr4, ''), 'Uncoded'),  
                     'Uncoded' ,  
                     'ASIA' ,  
                     'ASIA' ,  
                     'HKONG' ,  
                     'HONG KONG' ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     coalesce (nullif (source.postcd, ''), 'Uncoded'),  
                     'Uncoded' ,  
                     COALESCE (NULLIF(source.regagt,''),'Uncoded') ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                      COALESCE (NULLIF(source.phone,''),'Uncoded') ,  
                     COALESCE (NULLIF(source.fax ,''),'Uncoded') ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     'N' ,  
                     'N' ,  --FIX
                     'N' ,  --FIX
                     'N' ,  
                     'N' ,  
                     'N' ,  
                     'Y' ,  --FIX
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
                     'Uncoded',  
                     'Uncoded' ,  
                     'N' ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     'Uncoded'  
                   );  
	 SET @vn_rows_processed = @vn_rows_processed+@@ROWCOUNT

  
--RICO Hongkong  
--Participant Codes-------------------------  
  
MERGE EDW_Staging.premium_hk.company AS target  
        USING  
            ( 
			SELECT    DISTINCT  
                        Agt.acno,ISNULL(Agt.fname,'')AS fname,ISNULL(Agt.name,'') AS name,Agt.addr1,Agt.addr2,Agt.addr3,Agt.addr4,Agt.phone,Agt.regagt,Agt.fax,Agt.postcd
                        ,UPPER(pol.rico) AS rico 
			FROM 
					AW_SRC.premium_hongkong.uwd200_delta pol  
					LEFT JOIN AW_SRC.premium_hongkong.xmm600_delta Agt ON Agt.acno = pol.rico AND Agt.archived=0 AND agt.name NOT LIKE '%treaty%'
			WHERE   1=1--- pol.csftq = 'F'
  	        AND ISNULL(pol.rico,'') != ''  
	        AND EXISTS ( SELECT 1 FROM EDW_Staging.premium_hk.policy_postacquisition pa WHERE pa.policy = pol.policy AND pa.rencnt = pol.rencnt  )
			AND NOT EXISTS (SELECT 1 FROM DM_DataStandard.premium.TreatyParticipantMapStatic AS tpmsh WHERE tpmsh.TreatyCode = pol.rico AND tpmsh.source_key = 7)
			AND NOT EXISTS (SELECT 1 FROM DM_DataStandard.premium.TreatyParticipantMapStatic AS tpmsh WHERE tpmsh.ParticipantCode = pol.rico AND tpmsh.source_key = 7)
			AND pol.archived=0


			UNION  

			SELECT    DISTINCT  
                        Agt.acno,ISNULL(Agt.fname,'')AS fname,ISNULL(Agt.name,'') AS name,Agt.addr1,Agt.addr2,Agt.addr3,Agt.addr4,Agt.phone,Agt.regagt,Agt.fax,Agt.postcd
                        ,UPPER(pol.rico) AS rico 
			FROM 
					AW_SRC.premium_hongkong.clm301_delta AS pol
					LEFT JOIN AW_SRC.premium_hongkong.xmm600_delta Agt ON Agt.acno = pol.rico AND Agt.archived=0 AND agt.name NOT LIKE '%treaty%'
			WHERE  ISNULL(pol.rico,'') != ''  
			AND  1=1---pol.csftq = 'F'
	        AND EXISTS ( SELECT 1 FROM AW_SRC.Premium_hongkong.clm100_delta AS c 
						INNER JOIN EDW_Staging.premium_hk.policy_postacquisition pa ON pa.policy = c.policy AND pa.rencnt = c.rencnt WHERE c.claim = pol.claim AND c.archived =0)
			AND NOT EXISTS (SELECT 1 FROM DM_DataStandard.premium.TreatyParticipantMapStatic AS tpmsh WHERE tpmsh.TreatyCode = pol.rico AND tpmsh.source_key = 7)
			AND NOT EXISTS (SELECT 1 FROM DM_DataStandard.premium.TreatyParticipantMapStatic AS tpmsh WHERE tpmsh.ParticipantCode = pol.rico AND tpmsh.source_key = 7)
			AND pol.archived=0

			
			UNION  
			 -- Static list for participants not loaded above but are attached to a treaty
			  SELECT	DISTINCT
                        UPPER(tpms.ParticipantCode) AS acno ,ISNULL(Agt.fname,'') AS fname,tpms.ParticipantName AS Name,Agt.addr1 AS AddressLine1,Agt.addr2 AS AddressLine2,Agt.addr3 AS AddressLine3,Agt.addr4 AS AddressLine4,Agt.phone AS PhoneNumber,Agt.regagt AS regagt, Agt.fax AS FaxNumber,Agt.postcd AS PostalCode
						,UPPER(tpms.ParticipantCode) AS rico  
			FROM Dm_datastandard.premium.TreatyParticipantMapStatic AS tpms
			LEFT JOIN AW_SRC.premium_hongkong.xmm600_delta Agt ON Agt.acno = tpms.ParticipantCode AND Agt.archived=0
			  WHERE		source_key=7
			
            ) AS source  
        ON ( target.CompanyCode = 'PHK' + source.rico )  
	
          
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
            VALUES ( 'PHK' + RTRIM(LTRIM(source.rico)),  
                     COALESCE (NULLIF((source.fname + ISNULL(source.name,'')),''),'Uncoded') , 
                     ISNULL(source.name,'Uncoded') ,  
                     COALESCE(NULLIF(LTRIM(RTRIM((ISNULL(source.addr1,'') + ISNULL(source.addr2,'') + ISNULL(source.addr3,'') + ISNULL(source.addr4,'')))), ''), 'Uncoded'),  
                     'Uncoded' ,  
                     COALESCE (NULLIF(source.addr1,''), 'Uncoded'),    
                     COALESCE (NULLIF(source.addr2,''), 'Uncoded'),    
                     COALESCE (NULLIF(source.addr3,''), 'Uncoded'),    
                     COALESCE (NULLIF(source.addr4,''), 'Uncoded'),  
                     'Uncoded' ,  
                     'ASIA' ,  
                     'ASIA' ,  
                     'HKONG' ,  
                     'HONG KONG' ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     COALESCE (NULLIF (source.postcd, ''), 'Uncoded'),  
                     'Uncoded' ,  
                    COALESCE (NULLIF(source.regagt,''),'Uncoded') ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     COALESCE (NULLIF(source.phone,''),'Uncoded') ,  
                     COALESCE (NULLIF(source.fax ,''),'Uncoded') ,  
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
                     'Uncoded',
                     'Uncoded' ,  
                     'N' ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     'Uncoded'  
                   );  
   
           SET @vn_rows_processed = @vn_rows_processed+@@ROWCOUNT


 --Treaty Assured & Reassured Company codes--  
  MERGE EDW_Staging.premium_hk.company AS target  
        USING  
            ( SELECT DISTINCT  
                        'PHK'+pol.treaty AS acno,Agt.name,Agt.addr1,Agt.addr2,addr3,Agt.addr4,Agt.postcd,Agt.regagt,Agt.phone,Agt.fax  
              FROM      AW_SRC.premium_hongkong.xmm025 pol   
      INNER JOIN AW_SRC.premium_hongkong.xmm600_delta Agt ON Agt.acno = pol.treaty  
     WHERE  ISNULL(pol.treaty,'') != ''  
	 AND Agt.archived=0
    ) AS source  
        ON ( target.CompanyCode = source.acno )  
        WHEN MATCHED THEN  
            UPDATE SET  
                    target.AssuredFlag = 'Y' ,  
					target.ReassuredFlag = 'Y' ,  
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
            VALUES ( source.acno ,  
                     COALESCE (NULLIF(source.name,''),'Uncoded') ,   
                     ISNULL(source.name,'Uncoded') ,  
                     COALESCE(NULLIF(LTRIM(RTRIM((ISNULL(source.addr1,'') + ISNULL(source.addr2,'') + ISNULL(source.addr3,'') + ISNULL(source.addr4,'')))), ''), 'Uncoded'),  
                     'Uncoded' ,  
                     COALESCE (NULLIF(source.addr1,''), 'Uncoded'),    
                     COALESCE (NULLIF(source.addr2,''), 'Uncoded'),    
                     COALESCE (NULLIF(source.addr3,''), 'Uncoded'),    
                     COALESCE (NULLIF(source.addr4,''), 'Uncoded'),  
                     'Uncoded' ,  
                     'ASIA' ,  
                     'ASIA' ,  
                     'HKONG' ,  
                     'HONG KONG' ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                    COALESCE (NULLIF (source.postcd, ''), 'Uncoded'),  
                     'Uncoded' ,  
                     ISNULL(CAST(source.regagt AS VARCHAR(10)),'Uncoded') ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     'Uncoded' ,  
                     COALESCE (NULLIF(source.phone,''),'Uncoded') ,  
                     COALESCE (NULLIF(source.fax ,''),'Uncoded') ,  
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

		UPDATE EDW_Staging.premium_hk.company
		SET Address = AddressName;

	       SET @vn_rows_processed = @vn_rows_processed+@@ROWCOUNT

    /*Gather info for etl_controller*/
   --SET @vn_rows_processed = @@ROWCOUNT;

    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

    SELECT @vdt_data_datetime =
    (
        SELECT sql_date FROM ETL.dbo.day WHERE today = 1
    );

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = NULL,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    COMMIT TRANSACTION;

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
    BEGIN
        ROLLBACK TRANSACTION;
    END;

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

    SET @vs_user_message
        = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
          + CAST(@vn_max_event_id AS VARCHAR) + '.';

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = @vs_user_message,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    /*Log error in error_log table */

    EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
                                  @object_name = @vs_object_name,
                                  @user_message = @vs_user_message,
                                  @status = 0,
                                  @remedy = 'Contact EDW team';

    /*Raise error to SQL Agent*/

    SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();

    RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

END CATCH;

END
