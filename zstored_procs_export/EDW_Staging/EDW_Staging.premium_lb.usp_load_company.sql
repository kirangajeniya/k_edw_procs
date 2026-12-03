-- Database: EDW_Staging
-- Schema: premium_lb
-- Procedure: usp_load_company


CREATE PROCEDURE   premium_lb.usp_load_company
AS ​
/*********************
12-05-2020 Punna Reddy  Initial Version
*******************/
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
		
		TRUNCATE TABLE EDW_Staging.premium_lb.company;

--2.Stage Labuan Company Codes--

-------------------------Payee Codes-------------------------
				INSERT  INTO EDW_Staging.premium_lb.company 
                ( CompanyCode ,
                  CompanyName ,
                  LegalName ,
                  AddressName ,
                  AddressLine1 ,
                  AddressLine2 ,
                  AddressLine3 ,
                  AddressLine4 ,
                  DomicileCountry ,
                  DomicileCountryName ,
                  PostalCode ,
                  BrokerFlag ,
                  InsurerFlag ,
                  AssuredFlag ,
                  RSCBrokerFlag ,
                  OriginalBrokerFlag ,
                  CaptiveFlag ,
                  ReassuredFlag ,
                  ParticipantFlag ,
                  RPIIFlag ,     
                  ClaimantFlag ,
                  CLM_AssuredFlag ,
                  CLM_LossBrokerFlag ,
                  PayeeFlag ,
                  SettlementFlag ,
                  TransactionBrokerFlag ,
                  TransactionInsurerFlag ,
                  TransactionAssuredFlag 
                )
                SELECT DISTINCT
                        'PLB' + CONVERT(VARCHAR(50), LTRIM(RTRIM(bc.claim)))
                        + CONVERT(VARCHAR(10), LTRIM(RTRIM(bc.clmant))) AS CompanyCode ,
                        bc.clname AS CompanyName ,
                        bc.clname AS LegalName ,
                        bc.caddr1 + bc.caddr2 + bc.caddr3 + bc.caddr4 AS AddressName ,
                        bc.caddr1 AS AddressLine1 ,
                        bc.caddr2 AS AddressLine2 ,
                        bc.caddr3 AS AddressLine3 ,
                        bc.caddr4 AS AddressLine4 ,
                        'MALAY' AS DomicileCountry ,
                        'MALAYSIA' AS DomicileCountryName ,
                        bc.postcd AS PostalCode ,
                        'N' AS BrokerFlag ,
                        'N' AS InsurerFlag ,
                        'N' AS AssuredFlag ,
                        'N' AS RSCBrokerFlag ,
                        'N' AS OriginalBrokerFlag ,
                        'N' AS CaptiveFlag ,
                        'N' AS ReassuredFlag ,
                        'N' AS ParticipantFlag ,
                        'N' AS RPIIFlag ,
                        'Y' AS ClaimantFlag ,
                        'N' AS CLM_AssuredFlag ,
                        'N' AS CLM_LossBrokerFlag ,
                        'Y' AS PayeeFlag ,
                        'N' AS SettlementFlag ,
                        'N' AS TransactionBrokerFlag ,
                        'N' AS TransactionInsurerFlag ,
                        'N' AS TransactionAssuredFlag 
                FROM    AW_SRC.premium_labuan.clm110 bc
				WHERE   'PLB' + CONVERT(VARCHAR(50), LTRIM(RTRIM(bc.claim)))
                        + CONVERT(VARCHAR(10), LTRIM(RTRIM(bc.clmant))) NOT IN (
                        SELECT  CompanyCode
                        FROM    EDW_Staging.premium_lb.Company );


		MERGE EDW_Staging.premium_lb.company  AS target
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
                    ISNULL(xm.fax, '') AS fax,
				    aw_c.CodeValue,
		            aw_C.Description
           FROM     AW_SRC.premium_labuan.clm200 cl4
                    LEFT JOIN AW_SRC.premium_labuan.xmm600 xm ON cl4.acno = xm.acno
                    LEFT JOIN AW_SRC.premium_labuan.clm130 cl3 ON cl3.docno = cl4.docno
                                                              AND cl3.trnty1 = cl4.trnty1
                                                              AND cl3.trndat = cl4.trndat
					LEFT JOIN AW_SRC.premium_labuan.xmm011 AS x2 ON x2.cntry = xm.cntry
                    LEFT JOIN DM_DataStandard.premium.CountryMap AS cm ON cm.PremiumCountryCode = x2.cntry
                    LEFT JOIN DM_DataStandard.dbo.Country AS aw_c ON aw_c.CodeValue = cm.CountryCode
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
                    ISNULL(xm.fax, '') AS fax,
				    aw_c.CodeValue,
		            aw_C.Description
           FROM     AW_SRC.premium_labuan.clm200 cl4
                    LEFT JOIN AW_SRC.premium_labuan.xmm600 xm ON cl4.acno = xm.acno
                    LEFT JOIN AW_SRC.premium_labuan.clm130 cl3 ON cl3.docno = cl4.docno
                                                              AND cl3.trnty1 = cl4.trnty1
                                                              AND cl3.reldat = cl4.reldat
					LEFT JOIN AW_SRC.premium_labuan.xmm011 AS x2 ON x2.cntry = xm.cntry
                    LEFT JOIN DM_DataStandard.premium.CountryMap AS cm ON cm.PremiumCountryCode = x2.cntry
                    LEFT JOIN DM_DataStandard.dbo.Country AS aw_c ON aw_c.CodeValue = cm.CountryCode

            ) AS source
        ON ( target.CompanyCode =  source.PayeeCode)
        WHEN NOT MATCHED THEN
		  INSERT ( CompanyCode ,
                     CompanyName ,
                     LegalName ,
                     AddressName ,
                     AddressLine1 ,
                     AddressLine2 ,
                     AddressLine3 ,
                     AddressLine4 ,
                     DomicileCountry ,
                     DomicileCountryName ,
                     PostalCode ,
                     NAIC ,
                     PhoneNumber ,
                     FaxNumber ,
                      BrokerFlag ,
                     InsurerFlag ,
                     AssuredFlag ,
                     RSCBrokerFlag ,
                     OriginalBrokerFlag ,
                     CaptiveFlag ,
                     ReassuredFlag ,
                     ParticipantFlag ,
                     RPIIFlag ,
                     ClaimantFlag ,
                     CLM_AssuredFlag ,
                     CLM_LossBrokerFlag ,
                     PayeeFlag ,
                     SettlementFlag ,
                     TransactionBrokerFlag ,
                     TransactionInsurerFlag ,
                     TransactionAssuredFlag 
                   )
            VALUES ( source.Payeecode ,
                     source.fname + source.name ,
                     source.name ,
                     source.addr1 + source.addr2 + source.addr3 + source.addr4 ,
                     source.addr1 ,
                     source.addr2 ,
                     source.addr3 ,
                     source.addr4 ,
                     ISNULL(source.CodeValue,'MALAY') ,
                     ISNULL(source.Description,'MALAYSIA') ,
                     source.postcd ,
                     source.reg ,
                     source.phone ,
                     source.fax ,
                      'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Y' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' 
                   );

-------------------------Broker Codes-------------------------
        MERGE EDW_Staging.premium_lb.company  AS target
        USING
            ( SELECT DISTINCT
                        Agt.*,
						bt.Description AS brokertype,aw_c.CodeValue,CASE
																		   WHEN CHARINDEX('LABUAN', Agt.addr4) > 0 THEN 'LABUAN'
																		   WHEN CHARINDEX('LABUAN', Agt.addr3) > 0 THEN 'LABUAN'
																		   ELSE aw_C.Description            
																	   END AS Description
 
              FROM      AW_SRC.premium_labuan.xmm600 Agt
                        INNER JOIN AW_SRC.premium_labuan.uwm100 pol ON Agt.acno = pol.agent
						LEFT JOIN DM_DataStandard.dbo.DirectGD8Mapping bt ON bt.Broker_Type_Code = Agt.clicod COLLATE DATABASE_DEFAULT
						LEFT JOIN AW_SRC.premium_labuan.xmm011 AS x2 ON x2.cntry = agt.cntry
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
                     AddressLine1 ,
                     AddressLine2 ,
                     AddressLine3 ,
                     AddressLine4 ,
                     DomicileCountry ,
                     DomicileCountryName ,
                     PostalCode ,
                     NAIC ,
                     PhoneNumber ,
                     FaxNumber ,
                     BrokerFlag ,
                     InsurerFlag ,
                     AssuredFlag ,
                     RSCBrokerFlag ,
                     OriginalBrokerFlag ,
                     CaptiveFlag ,
                     ReassuredFlag ,
                     ParticipantFlag ,
                     RPIIFlag ,
                     ClaimantFlag ,
                     CLM_AssuredFlag ,
                     CLM_LossBrokerFlag ,
                     PayeeFlag ,
                     SettlementFlag ,
                     TransactionBrokerFlag ,
                     TransactionInsurerFlag ,
                     TransactionAssuredFlag ,
					 BrokerTypeCode ,
					 BrokerType
                   )
            VALUES ( 'PLB' + source.acno ,
                     source.fname + source.name ,
                     source.name ,
                     source.addr1 + source.addr2 + source.addr3 + source.addr4 ,
                     source.addr1 ,
                     source.addr2 ,
                     source.addr3 ,
                     source.addr4 ,
                     ISNULL(source.CodeValue,'MALAY'),
                     ISNULL(source.Description,'MALAYSIA') ,
                     source.postcd ,
                     source.reg ,
                     source.phone ,
                     source.fax ,
                     'Y' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Y' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Y' ,
                     'N' ,
                     'N' ,
					 source.clicod ,
					 source.brokertype
                   );

-------------------------Participant Codes-------------------------
        MERGE EDW_Staging.premium_lb.company  AS target
        USING
            ( SELECT	DISTINCT
                        pol.rico AS rico,Agt.name,Agt.fname,Agt.addr1,Agt.addr2,Agt.addr3,Agt.addr4,reg,Agt.postcd,Agt.phone,Agt.fax,Agt.email,aw_c.CodeValue,aw_C.Description
              FROM      AW_SRC.premium_labuan.uwd200 pol 
						LEFT JOIN AW_SRC.premium_labuan.xmm600 Agt ON Agt.acno = pol.rico
						LEFT JOIN AW_SRC.premium_labuan.xmm011 AS x2 ON x2.cntry = agt.cntry
                        LEFT JOIN DM_DataStandard.premium.CountryMap AS cm ON cm.PremiumCountryCode = x2.cntry
                        LEFT JOIN DM_DataStandard.dbo.Country AS aw_c ON aw_c.CodeValue = cm.CountryCode

			  WHERE 	(ISNULL(Agt.acno,'') != '' OR pol.rico = 'STAT')
						and pol.rico not in (select CompanyCode from DM_DataStandard.premium.ParticipantStatic)
			  UNION		
              
			  SELECT	DISTINCT
                        UPPER(pol.rico) AS rico,part.name,part.fname,part.addr1,part.addr2,part.addr3,part.addr4,part.reg,part.postcd,part.phone,part.fax,part.email,aw_c.CodeValue,aw_C.Description
					
              FROM      AW_SRC.premium_labuan.clm301 pol 
						INNER JOIN AW_SRC.premium_labuan.xmm600 part ON pol.rico = part.acno
						LEFT JOIN AW_SRC.premium_labuan.xmm025 tty ON tty.treaty = pol.rico
						LEFT JOIN AW_SRC.premium_labuan.xmm011 AS x2 ON x2.cntry = part.cntry
                        LEFT JOIN DM_DataStandard.premium.CountryMap AS cm ON cm.PremiumCountryCode = x2.cntry
                        LEFT JOIN DM_DataStandard.dbo.Country AS aw_c ON aw_c.CodeValue = cm.CountryCode

			  WHERE 	
						tty.treaty IS NULL
			  UNION
			  -- Static list for participants not loaded above but are attached to a treaty

			  SELECT	DISTINCT
                        UPPER(CompanyCode) ,CompanyName,'' AS LegalName,AddressLine1,AddressLine2,AddressLine3,AddressLine4,NAIC,PostalCode,PhoneNumber,FaxNumber,EMailAddress,aw_c.CodeValue,aw_C.Description
              FROM      DM_DataStandard.premium.ParticipantStatic p
						INNER JOIN dm_datastandard.premium.treatyparticipantmapStatic tp on tp.Participantcode = 'PLB'+ CompanyCode
						LEFT JOIN AW_SRC.premium_labuan.xmm600 part ON REPLACE(tp.ParticipantCode,'PLB','') = part.acno 
						LEFT JOIN AW_SRC.premium_labuan.xmm011 AS x2 ON x2.cntry = part.cntry
                        LEFT JOIN DM_DataStandard.premium.CountryMap AS cm ON cm.PremiumCountryCode = x2.cntry
                        LEFT JOIN DM_DataStandard.dbo.Country AS aw_c ON aw_c.CodeValue = cm.CountryCode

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
                     AddressLine1 ,
                     AddressLine2 ,
                     AddressLine3 ,
                     AddressLine4 ,
                     DomicileCountry ,
                     DomicileCountryName ,
                     PostalCode ,
                     NAIC ,
                     PhoneNumber ,
                     FaxNumber  ,
                     BrokerFlag ,
                     InsurerFlag ,
                     AssuredFlag ,
                     RSCBrokerFlag ,
                     OriginalBrokerFlag ,
                     CaptiveFlag ,
                     ReassuredFlag ,
                     ParticipantFlag ,
                     RPIIFlag ,
                     ClaimantFlag ,
                     CLM_AssuredFlag ,
                     CLM_LossBrokerFlag ,
                     PayeeFlag ,
                     SettlementFlag ,
                     TransactionBrokerFlag ,
                     TransactionInsurerFlag ,
                     TransactionAssuredFlag 
                   )
            VALUES ( 'PLB' + source.rico ,
                     ISNULL(SOURCE.fname + SOURCE.NAME,'Uncoded') ,
                     ISNULL(source.name,'Uncoded') ,
                     ISNULL(source.addr1 + source.addr2 + source.addr3 + source.addr4,'Uncoded') ,
                     ISNULL(source.addr1,'Uncoded') ,
                     ISNULL(source.addr2,'Uncoded') ,
                     ISNULL(source.addr3,'Uncoded') ,
                     ISNULL(source.addr4,'Uncoded') ,
                     ISNULL(source.CodeValue,'MALAY'),
                     ISNULL(source.Description,'MALAYSIA') ,
                     ISNULL(source.postcd,'Uncoded') ,
                     ISNULL(CAST(source.reg AS VARCHAR(10)),'Uncoded') ,
                     ISNULL(source.phone,'Uncoded') ,
                     ISNULL(source.fax,'Uncoded') ,
                      'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Y' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' 
                   );
				   
-------------------------Assured Codes-------------------------
        MERGE EDW_Staging.premium_lb.company  AS target
        USING
            ( 
			SELECT DISTINCT a.acno + '_' + a.name AS acno,a.name,a.addr1,a.addr2,a.addr3,a.addr4,a.postcd,a.reg,a.phone,a.fax,a.CodeValue,a.Description
            FROM 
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
					p.trndat,aw_c.CodeValue,aw_C.Description,
					RANK() OVER ( PARTITION BY p.policy, p.rencnt ORDER BY p.endcnt DESC ) AS is_current
            FROM    AW_SRC.premium_labuan.uwm100 p
                    LEFT JOIN AW_SRC.premium_labuan.xmm600 i ON i.acno = p.insref
					LEFT JOIN AW_SRC.premium_labuan.xmm011 AS x2 ON x2.cntry = i.cntry
                    LEFT JOIN DM_DataStandard.premium.CountryMap AS cm ON cm.PremiumCountryCode = x2.cntry
                    LEFT JOIN DM_DataStandard.dbo.Country AS aw_c ON aw_c.CodeValue = cm.CountryCode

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
                     AddressLine1 ,
                     AddressLine2 ,
                     AddressLine3 ,
                     AddressLine4 ,
                     DomicileCountry ,
                     DomicileCountryName ,
                     PostalCode ,
                     NAIC ,
                     PhoneNumber ,
                     FaxNumber ,
                     BrokerFlag ,
                     InsurerFlag ,
                     AssuredFlag ,
                     RSCBrokerFlag ,
                     OriginalBrokerFlag ,
                     CaptiveFlag ,
                     ReassuredFlag ,
                     ParticipantFlag ,
                     RPIIFlag ,
                     ClaimantFlag ,
                     CLM_AssuredFlag ,
                     CLM_LossBrokerFlag ,
                     PayeeFlag ,
                     SettlementFlag ,
                     TransactionBrokerFlag ,
                     TransactionInsurerFlag ,
                     TransactionAssuredFlag 
  )
            VALUES ( 'PLB' + source.acno ,
                     source.name ,
                     source.name ,
                     source.addr1 + source.addr2 + source.addr3 + source.addr4 ,
                     source.addr1 ,
                     source.addr2 ,
                     source.addr3 ,
                     source.addr4 ,
                     ISNULL(source.CodeValue,'MALAY'),
                     ISNULL(source.Description,'MALAYSIA') ,
                     source.postcd ,
                     source.reg ,
                     source.phone ,
                     source.fax ,
                     'N' ,
                     'N' ,
                     'Y' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Y' 
                   );

-------------------------Cedant/Reassured Codes-------------------------
        MERGE EDW_Staging.premium_lb.company  AS target
        USING
            ( SELECT DISTINCT
                        ced.*,aw_c.CodeValue,aw_C.Description

              FROM      AW_SRC.premium_labuan.xmm600 ced
                        INNER JOIN AW_SRC.premium_labuan.uwm100 pol ON ced.acno = pol.cedco
						LEFT JOIN AW_SRC.premium_labuan.xmm011 AS x2 ON x2.cntry = ced.cntry
                        LEFT JOIN DM_DataStandard.premium.CountryMap AS cm ON cm.PremiumCountryCode = x2.cntry
                        LEFT JOIN DM_DataStandard.dbo.Country AS aw_c ON aw_c.CodeValue = cm.CountryCode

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
                     AddressLine1 ,
                     AddressLine2 ,
                     AddressLine3 ,
                     AddressLine4 ,
                     DomicileCountry ,
                     DomicileCountryName ,
                     PostalCode ,
                     NAIC ,
                     PhoneNumber ,
                     FaxNumber  ,
                     BrokerFlag ,
                     InsurerFlag ,
                     AssuredFlag ,
                     RSCBrokerFlag ,
                     OriginalBrokerFlag ,
                     CaptiveFlag ,
                     ReassuredFlag ,
                     ParticipantFlag ,
                     RPIIFlag ,
                     ClaimantFlag ,
                     CLM_AssuredFlag ,
                     CLM_LossBrokerFlag ,
                     PayeeFlag ,
                     SettlementFlag ,
                     TransactionBrokerFlag ,
                     TransactionInsurerFlag ,
                     TransactionAssuredFlag 
                   )
            VALUES ( 'PLB' + source.acno ,
                     source.fname + source.name ,
                     source.name ,
                     source.addr1 + source.addr2 + source.addr3 + source.addr4 ,
                     source.addr1 ,
                     source.addr2 ,
                     source.addr3 ,
                     source.addr4 ,
                     ISNULL(source.CodeValue,'MALAY'),
                     ISNULL(source.Description,'MALAYSIA') ,
                     source.postcd ,
                     source.reg ,
                     source.phone ,
                     source.fax ,
                    'N' ,
                     'N' , --Fix
                     'N' , --Fix
                     'N' ,
                     'N' ,
                     'N' ,
                     'Y' , --Fix
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'N' ,
                     'Y' 
                   );

---update default values
UPDATE c
SET Address	=isnull(c.Addressname,'Uncoded')
    ,AddressLine5 = ISNULL(AddressLine5,'Uncoded')
	,DomicileRegion	=isnull(c.DomicileRegion,'ASIA')
	,DomicileRegionName	=isnull(c.DomicileRegionName,'ASIA')
	,DomicileCountry	=isnull(c.DomicileCountry,'MALAY')
	,DomicileCountryName	=isnull(c.DomicileCountryName,'MALAYSIA')
	,DomicileState	=isnull(c.DomicileState,'Uncoded')
	,DomicileStateName	=isnull(c.DomicileStateName,'Uncoded')
	,PostalCode	=isnull(c.PostalCode,'Uncoded')
	,Fortune500	=isnull(c.Fortune500,'Uncoded')
	,NAIC	=isnull(c.NAIC,'Uncoded')
	,MarketCapital	=isnull(c.MarketCapital,'Uncoded')
	,AnnualRevenue	=isnull(c.AnnualRevenue,'Uncoded')
	,DunnandBradstreetNumber	=isnull(c.DunnandBradstreetNumber,'Uncoded')
	,PhoneNumber	=isnull(c.PhoneNumber,'Uncoded')
	,FaxNumber	=isnull(c.FaxNumber,'Uncoded')
	,SICCode	=isnull(c.SICCode,'Uncoded')
	,Ticker	=isnull(c.Ticker,'Uncoded')
	,AMBestRating	=isnull(c.AMBestRating,'Uncoded')
	,BrokerFlag	=isnull(c.BrokerFlag,'N')
	,InsurerFlag	=isnull(c.InsurerFlag,'N')
	,AssuredFlag	=isnull(c.AssuredFlag,'N')
	,RSCBrokerFlag	=isnull(c.RSCBrokerFlag,'N')
	,OriginalBrokerFlag	=isnull(c.OriginalBrokerFlag,'N')
	,CaptiveFlag	=isnull(c.CaptiveFlag,'N')
	,ReassuredFlag = ISNULL(c.ReassuredFlag,'N')
	,ParticipantFlag	=isnull(c.ParticipantFlag,'N')
	,RPIIFlag	=isnull(c.RPIIFlag,'N')
	,RPIIEffectiveFrom	=isnull(c.RPIIEffectiveFrom,'Uncoded')
	,RPIIEffectiveTo	=isnull(c.RPIIEffectiveTo,'Uncoded')
	,ParentDBNumber	=isnull(c.ParentDBNumber,'Uncoded')
	,ClaimantFlag	=isnull(c.ClaimantFlag,'N')
	,CLM_AssuredFlag	=isnull(c.CLM_AssuredFlag,'N')
	,CLM_LossBrokerFlag	=isnull(c.CLM_LossBrokerFlag,'N')
	,PayeeFlag	=isnull(c.PayeeFlag,'N')
	,SettlementFlag	=isnull(c.SettlementFlag,'N')
	,TransactionBrokerFlag	=isnull(c.TransactionBrokerFlag,'N')
	,TransactionInsurerFlag	=isnull(c.TransactionInsurerFlag,'N')
	,TransactionAssuredFlag	=isnull(c.TransactionAssuredFlag,'N')
	,SL_Licence_No	=isnull(c.SL_Licence_No,'Uncoded')
	,SLA_Number	=isnull(c.SLA_Number,'Uncoded')
	,TotRevenue	=isnull(c.TotRevenue,'Uncoded')
	,ULCarrierFlag	=isnull(c.ULCarrierFlag,'N')
	,EMailAddress	=isnull(c.EMailAddress,'Uncoded')
	,Zone	=isnull(c.Zone,'Uncoded')
	,DRBrokerType	=isnull(c.DRBrokerType,'N')
	,DRBrokerDesignation	=isnull(c.DRBrokerDesignation,'Uncoded')
	,DRPartnerType	=isnull(c.DRPartnerType,'Uncoded')
	,DRNotForProfitFlag	=isnull(c.DRNotForProfitFlag,'Uncoded')
	,BrokerTypeCode	=isnull(c.BrokerTypeCode,'Uncoded')
	,BrokerType	=isnull(c.BrokerType,'Uncoded')
FROM EDW_Staging.premium_lb.company AS c;

		
		--Overrite exception ML Brokers
		--as per Finance requests
		UPDATE EDW_Staging.premium_lb.company 
		SET		BrokerTypeCode = 'ML',
				BrokerType = 'Manulife'
		WHERE	BrokerFlag = 'Y'
				AND CompanyCode IN ('PLBC999SDF','PLBC999SD8')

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

