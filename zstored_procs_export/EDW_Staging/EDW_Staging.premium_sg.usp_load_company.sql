-- Database: EDW_Staging
-- Schema: premium_sg
-- Procedure: usp_load_company


CREATE PROCEDURE   premium_sg.usp_load_company
AS ​
/*********************
12-05-2020 Punna Reddy  Initial Version
05-12-2023 Masha Shtaveman - added COLLATE for Assured Singapore yto avoid duplicates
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
		
		TRUNCATE TABLE EDW_Staging.premium_sg.company;

		--1. Stage Singapore Company Codes--
		/*Create claim's policy list to consider post AW acquisition*/
			DECLARE @days_tostage INT = (SELECT control_value_int FROM EDW_PREPROD.edw2.build_control WHERE control_name ='premium_days_to_stage')

			IF EXISTS ( SELECT  1
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('TEMPDB.DBO.#CLMENTRY'))
            DROP TABLE #CLMENTRY;

            SELECT  DISTINCT
                    c.claim ,
                    c.policy ,
                    c.rencnt
            INTO    #CLMENTRY
            FROM    AW_SRC.premium_singapore.clm100 c
            WHERE    
					(CAST(c.entdat AS DATE) >= '2015-04-01' AND c.entdat >= DATEADD(day,-@days_tostage, GETDATE()) )
                    OR EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm130 gp where c.claim = gp.claim AND CAST(ISNULL(gp.trndat,gp.entdat) AS DATE) >= '2015-04-01' AND CAST(ISNULL(gp.trndat,gp.entdat) AS DATE) >= DATEADD(day,-@days_tostage, GETDATE() ))
					OR EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm131 gr where c.claim = gr.claim AND CAST(ISNULL(gr.trndat,gr.entdat) AS DATE) >= '2015-04-01' AND CAST(ISNULL(gr.trndat,gr.entdat) AS DATE) >= DATEADD(day,-@days_tostage, GETDATE() ))
					OR EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm301 cp where c.claim = cp.claim AND CAST(ISNULL(cp.trndat,cp.entdat) AS DATE) >= '2015-04-01' AND CAST(ISNULL(cp.trndat,cp.entdat) AS DATE) >= DATEADD(day,-@days_tostage, GETDATE() ))
					OR EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm300 cr where c.claim = cr.claim AND CAST(cr.entdat AS DATE) >= '2015-04-01' AND CAST(cr.entdat AS DATE) >= DATEADD(day,-@days_tostage, GETDATE() ))

			CREATE INDEX ix_claim ON #CLMENTRY(claim)
                    
        /*Create dataset for post acquisition policies*/
        IF EXISTS ( SELECT  1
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
        INSERT  INTO EDW_Staging.premium_sg.company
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
                SELECT payee.* 
				FROM 
				(
				SELECT DISTINCT
                        'PSG' + CONVERT(VARCHAR(50), LTRIM(RTRIM(bc.claim)))
                        + CONVERT(VARCHAR(10), LTRIM(RTRIM(bc.clmant))) AS CompanyCode ,
                        bc.clname AS CompanyName ,
                        bc.clname AS LegalName ,
                        bc.caddr1 + bc.caddr2 + bc.caddr3 + bc.caddr4 AS AddressName ,
                        bc.caddr1 AS AddressLine1 ,
                        bc.caddr2 AS AddressLine2 ,
                        bc.caddr3 AS AddressLine3 ,
                        bc.caddr4 AS AddressLine4 ,
                        'SINGA' AS DomicileCountry ,
                        'Singapore' AS DomicileCountryName ,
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

                FROM    AW_SRC.premium_singapore.Clm110 bc
						INNER JOIN #CLMENTRY pac ON pac.claim = bc.claim
				
				UNION

				SELECT	DISTINCT
                        'PSG' + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                        + CONVERT(VARCHAR(10), LTRIM(RTRIM(bc.clmant))) AS CompanyCode ,
                        TRIM(CHAR(9) + ' ' FROM c.name1) AS CompanyName ,
                        TRIM(CHAR(9) + ' ' FROM c.name1) AS LegalName ,
                        c.addr1 + c.addr2 + c.addr3 + c.addr4 AS AddressName ,
                        c.addr1 AS AddressLine1 ,
                        c.addr2 AS AddressLine2 ,
                        c.addr3 AS AddressLine3 ,
                        c.addr4 AS AddressLine4 ,
                        'SINGA' AS DomicileCountry ,
                        'Singapore' AS DomicileCountryName ,
                        c.postcd AS PostalCode ,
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
                FROM    
						AW_SRC.premium_singapore.clm100 c
						INNER JOIN #CLMENTRY pac ON pac.claim = c.claim
						JOIN AW_SRC.premium_singapore.Clm120 bc ON c.claim = bc.claim  
				WHERE 	c.claim in	('NSA1601209',
									'NSA1601210',
									'NSF1600066')
						) payee
				WHERE
						payee.CompanyCode NOT IN (SELECT  CompanyCode  FROM    EDW_Staging.premium_sg.company )

-------------------------Payee Singapore-------------------------
 
MERGE EDW_Staging.premium_sg.company AS target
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
                    ISNULL(xm.fax, '') AS fax,
		            aw_c.CodeValue,
		            aw_C.Description
           FROM     AW_SRC.premium_singapore.Clm200 cl4
					LEFT JOIN AW_SRC.premium_singapore.xmm600 xm ON cl4.acno = xm.acno
                    LEFT JOIN AW_SRC.premium_singapore.Clm130 cl3 ON cl3.docno = cl4.docno
                                                              AND cl3.trnty1 = cl4.trnty1
                                                              AND cl3.trndat = cl4.trndat
					INNER JOIN #CLMENTRY pac ON pac.claim = cl3.claim 
					LEFT JOIN AW_SRC.premium_singapore.xmm011 AS x2 ON x2.cntry = xm.cntry
                    LEFT JOIN DM_DataStandard.premium.CountryMap AS cm ON cm.PremiumCountryCode = x2.cntry
                    LEFT JOIN DM_DataStandard.dbo.Country AS aw_c ON aw_c.CodeValue = cm.CountryCode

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
                    ISNULL(xm.fax, '') AS fax,
					aw_c.CodeValue,
		            aw_C.Description
           FROM     AW_SRC.premium_singapore.Clm200 cl4
					LEFT JOIN AW_SRC.premium_singapore.xmm600 xm ON cl4.acno = xm.acno
                    LEFT JOIN AW_SRC.premium_singapore.Clm130 cl3 ON cl3.docno = cl4.docno
                                                              AND cl3.trnty1 = cl4.trnty1
                                                              AND cl3.reldat = cl4.reldat
					INNER JOIN #CLMENTRY pac ON pac.claim = cl3.claim
					LEFT JOIN AW_SRC.premium_singapore.xmm011 AS x2 ON x2.cntry = xm.cntry
                    LEFT JOIN DM_DataStandard.premium.CountryMap AS cm ON cm.PremiumCountryCode = x2.cntry
                    LEFT JOIN DM_DataStandard.dbo.Country AS aw_c ON aw_c.CodeValue = cm.CountryCode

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
                     AddressLine1 ,
                     AddressLine2 ,
                     AddressLine3 ,
                     AddressLine4 ,
                     DomicileCountry ,
                     DomicileCountryName ,
                     PostalCode ,
                     NAIC ,
                     PhoneNumber ,
                     FaxNumber,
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
            VALUES ( source.PayeeCode,
                     source.fname + source.name ,
                     source.name ,
                     source.addr1 + source.addr2 + source.addr3 + source.addr4 ,
                     source.addr1 ,
                     source.addr2 ,
                     source.addr3 ,
                     source.addr4 ,
                     ISNULL(source.CodeValue,'SINGA') ,
                     ISNULL(source.Description,'SINGAPORE') ,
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
 

---Brokers
MERGE EDW_Staging.premium_sg.company AS target

        USING
            (SELECT DISTINCT    Agt.acno ,
					agt.name ,
					agt.fname AS fname ,
					agt.addr1 AS addr1 ,
					agt.addr2 AS addr2 ,
					agt.addr3 AS addr3 ,
					agt.addr4 AS addr4 ,
					agt.postcd AS postcd ,
					agt.reg AS reg ,
					agt.phone AS phone ,
					agt.fax AS fax,
					aw_c.CodeValue,
					aw_C.Description,agt.clicod,bt.Description AS brokertype
    FROM      AW_SRC.premium_singapore.xmm600 Agt
            INNER JOIN AW_SRC.premium_singapore.uwm100 pol ON Agt.acno = pol.agent
			INNER JOIN #postacquisition_policy pa ON pa.policy = pol.policy AND pa.rencnt = pol.rencnt
			LEFT JOIN DM_DataStandard.dbo.DirectGD8Mapping bt ON bt.Broker_Type_Code = Agt.clicod COLLATE DATABASE_DEFAULT
			LEFT JOIN AW_SRC.premium_singapore.xmm011 AS x2 ON x2.cntry = Agt.cntry
            LEFT JOIN DM_DataStandard.premium.CountryMap AS cm ON cm.PremiumCountryCode = x2.cntry
            LEFT JOIN DM_DataStandard.dbo.Country AS aw_c ON aw_c.CodeValue = cm.CountryCode
			) AS source
			        ON ( target.CompanyCode = 'PSG' + source.acno )

        WHEN MATCHED THEN
            UPDATE SET
                    target.BrokerFlag = 'Y' ,
                    target.RSCBrokerFlag = 'Y' ,
                    target.TransactionBrokerFlag = 'Y' ,
                    target.OriginalBrokerFlag = 'Y' ,
	                target.BrokerTypeCode = source.clicod ,
	                target.BrokerType = source.brokertype 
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
					 BrokerTypeCode,
					 BrokerType
                   )
            VALUES ( 'PSG' + source.acno ,
                     source.fname + source.name ,
                     source.name ,
                     source.addr1 + source.addr2 + source.addr3 + source.addr4 ,
                     source.addr1 ,
                     source.addr2 ,
                     source.addr3 ,
                     source.addr4 ,
                     ISNULL(source.CodeValue,'SINGA') ,
                     ISNULL(source.Description,'SINGAPORE') ,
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
					 source.clicod,
					 source.brokertype
                   );



-------------------------Participant Codes-------------------------
MERGE EDW_Staging.premium_sg.company AS target

        USING
            ( SELECT	DISTINCT
                        pol.rico AS rico,Agt.name,Agt.fname,Agt.addr1,Agt.addr2,Agt.addr3,Agt.addr4,aw_c.CodeValue,aw_c.Description,reg,Agt.postcd,Agt.phone,Agt.fax,Agt.email
              FROM      AW_SRC.premium_singapore.uwd200 pol 
						INNER JOIN #postacquisition_policy pa ON pa.policy = pol.policy AND pa.rencnt = pol.rencnt
						LEFT JOIN AW_SRC.premium_singapore.xmm600 Agt ON Agt.acno = pol.rico
						LEFT JOIN AW_SRC.premium_singapore.xmm011 AS x2 ON x2.cntry = agt.cntry
                        LEFT JOIN DM_DataStandard.premium.CountryMap AS cm ON cm.PremiumCountryCode = x2.cntry
                        LEFT JOIN DM_DataStandard.dbo.Country AS aw_c ON aw_c.CodeValue = cm.CountryCode

			  WHERE 	(ISNULL(Agt.acno,'') != '' OR pol.rico = 'STAT')
						and pol.rico not in (select CompanyCode from DM_DataStandard.premium.ParticipantStatic)

			  UNION		
              
			  SELECT	DISTINCT
                        UPPER(pol.rico) AS rico,part.name,part.fname,part.addr1,part.addr2,part.addr3,part.addr4,aw_c.CodeValue,aw_c.Description,part.reg,part.postcd,part.phone,part.fax,part.email
					
              FROM      AW_SRC.premium_singapore.clm301 pol 
						INNER JOIN AW_SRC.premium_singapore.clm100 c on c.claim = pol.claim
						INNER JOIN #postacquisition_policy pa ON pa.policy = c.policy AND pa.rencnt = c.rencnt
						INNER JOIN AW_SRC.premium_singapore.xmm600 part ON pol.rico = part.acno
						LEFT JOIN AW_SRC.premium_singapore.xmm025 tty ON tty.treaty = pol.rico
						LEFT JOIN AW_SRC.premium_singapore.xmm011 AS x2 ON x2.cntry = part.cntry
                        LEFT JOIN DM_DataStandard.premium.CountryMap AS cm ON cm.PremiumCountryCode = x2.cntry
                        LEFT JOIN DM_DataStandard.dbo.Country AS aw_c ON aw_c.CodeValue = cm.CountryCode
			  WHERE 	
						tty.treaty IS NULL

			  UNION
			  
			  -- Static list for participants not loaded above but are attached to a treaty
			  SELECT	DISTINCT
                        UPPER(CompanyCode) ,CompanyName,'' AS LegalName,part.addr1,part.addr2,part.addr3,part.addr4,aw_c.CodeValue,aw_c.Description,part.reg,part.postcd,part.phone,part.fax,part.email
              FROM      DM_DataStandard.premium.ParticipantStatic p
						INNER JOIN dm_datastandard.premium.treatyparticipantmapStatic tp on tp.Participantcode = 'PSG'+ CompanyCode
						LEFT JOIN AW_SRC.premium_singapore.xmm600 part ON REPLACE(tp.ParticipantCode,'PSG','') = part.acno 
						LEFT JOIN AW_SRC.premium_singapore.xmm011 AS x2 ON x2.cntry = part.cntry
                        LEFT JOIN DM_DataStandard.premium.CountryMap AS cm ON cm.PremiumCountryCode = x2.cntry
                       LEFT JOIN DM_DataStandard.dbo.Country AS aw_c ON aw_c.CodeValue = cm.CountryCode
			  where		source_key=5
			    
				UNION 
			  ---XOL participants
			  SELECT DISTINCT 
                      UPPER(TPMS.ParticipantCode) AS acno,TPMS.ParticipantName,ISNULL(Agt.fname, '') AS fname,Agt.addr1,Agt.addr2,Agt.addr3,Agt.addr4,aw_c.CodeValue,aw_c.Description,Agt.reg,Agt.postcd, Agt.phone,Agt.fax,agt.email
			  FROM DM_DataStandard.premium.TreatyParticipantMapStatic AS TPMS
			  LEFT JOIN AW_SRC.premium_singapore.xmm600 Agt ON Agt.acno = tpms.ParticipantCode 
			  LEFT JOIN AW_SRC.premium_singapore.xmm011 AS x2 ON x2.cntry = agt.cntry
              LEFT JOIN DM_DataStandard.premium.CountryMap AS cm ON cm.PremiumCountryCode = x2.cntry
              LEFT JOIN DM_DataStandard.dbo.Country AS aw_c ON aw_c.CodeValue = cm.CountryCode
			  WHERE TPMS.source_key = 5
			  AND is_xol =1

            ) AS source
        ON ( target.CompanyCode = 'PSG' +source.rico )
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
            VALUES ( 'PSG' + source.rico ,
                     CASE	WHEN source.rico = 'STAT' THEN 'Singapore Statutory RI' 
							ELSE ISNULL(SOURCE.fname + SOURCE.NAME,'Uncoded') END ,
                     ISNULL(source.name,'Uncoded') ,
                     ISNULL(source.addr1 + source.addr2 + source.addr3 + source.addr4,'Uncoded') ,
                     ISNULL(source.addr1,'Uncoded') ,
                     ISNULL(source.addr2,'Uncoded') ,
                     ISNULL(source.addr3,'Uncoded') ,
                     ISNULL(source.addr4,'Uncoded') ,
                     ISNULL(source.CodeValue,'SINGA'),
                     ISNULL(source.Description,'SINGAPORE') ,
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


-------------------------Assured Singapore-------------------------
        MERGE EDW_Staging.premium_sg.company AS target
        USING
            ( 
			SELECT DISTINCT a.acno + '_' + a.name COLLATE SQL_Latin1_General_CP1251_CI_AS AS acno,a.fname,a.name,a.addr1,a.addr2,a.addr3,a.addr4,a.postcd,a.reg,a.phone,a.fax,a.CodeValue,a.Description FROM 
			(SELECT RTRIM(LTRIM(p.insref)) AS acno ,
                    TRIM(CHAR(9) + ' ' FROM p.name1) AS name,
					i.fname,
					i.addr1,
					i.addr2,
					i.addr3,
					i.addr4,
					i.postcd,
					i.reg,
					i.phone,
					i.fax,
					p.trndat,
					aw_c.CodeValue,aw_c.Description,
					RANK() OVER ( PARTITION BY p.policy, p.rencnt ORDER BY p.endcnt DESC ) AS is_current
            FROM    AW_SRC.premium_singapore.uwm100 p
					INNER JOIN #postacquisition_policy pa ON pa.policy = p.policy AND pa.rencnt = p.rencnt
                    LEFT JOIN AW_SRC.premium_singapore.xmm600 i ON i.acno = p.insref
					LEFT JOIN AW_SRC.premium_singapore.xmm011 AS x2 ON x2.cntry = i.cntry
                    LEFT JOIN DM_DataStandard.premium.CountryMap AS cm ON cm.PremiumCountryCode = x2.cntry
                    LEFT JOIN DM_DataStandard.dbo.Country AS aw_c ON aw_c.CodeValue = cm.CountryCode

            WHERE   p.branch = 'SB'
					AND (p.releas = 1 OR (p.releas= 0 AND p.endcnt=0))
					) a 
			WHERE	a.is_current = 1
					AND ISNULL(a.acno,'') != ''
			) AS source
        ON ( target.CompanyCode =  source.acno )
        WHEN MATCHED THEN
            UPDATE SET
                    target.AssuredFlag = 'Y' ,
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
            VALUES ( 'PSG' + source.acno ,
                     source.name ,
                     source.name ,
                     source.addr1 + source.addr2 + source.addr3 + source.addr4 ,
                     source.addr1 ,
                     source.addr2 ,
                     source.addr3 ,
                     source.addr4 ,
                     ISNULL(source.CodeValue,'SINGA') ,
                     ISNULL(source.Description,'SINGAPORE') ,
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

-------------------------Cedant Singapore-------------------------
        MERGE EDW_Staging.premium_sg.company AS target
        USING
            ( SELECT DISTINCT
                        ced.*,aw_c.CodeValue,aw_c.Description
              FROM      AW_SRC.premium_singapore.xmm600 ced
                        INNER JOIN AW_SRC.premium_singapore.uwm100 pol ON ced.acno = pol.cedco
						INNER JOIN #postacquisition_policy pa ON pa.policy =pol.policy AND pa.rencnt = pol.rencnt
						LEFT JOIN AW_SRC.premium_singapore.xmm011 AS x2 ON x2.cntry = ced.cntry
                        LEFT JOIN DM_DataStandard.premium.CountryMap AS cm ON cm.PremiumCountryCode = x2.cntry
                        LEFT JOIN DM_DataStandard.dbo.Country AS aw_c ON aw_c.CodeValue = cm.CountryCode

            ) AS source
        ON ( target.CompanyCode = 'PSG'+source.acno )
        WHEN MATCHED THEN
            UPDATE SET
                    ReassuredFlag = 'Y' ,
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
            VALUES ( 'PSG' + source.acno ,
                     source.fname + source.name ,
                     source.name ,
                     source.addr1 + source.addr2 + source.addr3 + source.addr4 ,
                     source.addr1 ,
                     source.addr2 ,
                     source.addr3 ,
                     source.addr4 ,
                     ISNULL(source.CodeValue,'SINGA') ,
                     ISNULL(source.Description,'SINGAPORE') ,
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

      
		IF NOT EXISTS (SELECT 1 FROM EDW_Staging.premium_sg.company WHERE CompanyCode = 'PA_ALL_01')
			INSERT INTO EDW_Staging.premium_sg.company
                    ( CompanyCode ,
                      CompanyName ,
                      LegalName ,
					  AddressName ,
					  AddressLine1 ,
                      AddressLine2 ,
                      AddressLine3 ,
                      AddressLine4 ,
                      NAIC ,
                      AssuredFlag ,
                      ReassuredFlag ,
                      TransactionAssuredFlag 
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
                     'Y' ,
                     'Y' ,
                     'Y' 
                   );

---update default values
UPDATE c
SET Address	=isnull(c.AddressName,'Uncoded')
    ,AddressLine5 = ISNULL(AddressLine5,'Uncoded')
	,DomicileRegion	=isnull(c.DomicileRegion,'ASIA')
	,DomicileRegionName	=isnull(c.DomicileRegionName,'ASIA')
	,DomicileCountry	=isnull(c.DomicileCountry,'SINGA')
	,DomicileCountryName	=isnull(c.DomicileCountryName,'SINGAPORE')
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
FROM EDW_Staging.premium_sg.company AS c;

		--Overrite exception ML Brokers
		--as per Finance requests
		UPDATE EDW_Staging.premium_sg.company
		SET		BrokerTypeCode = 'ML',
				BrokerType = 'Manulife'
		WHERE	BrokerFlag = 'Y'
				AND CompanyCode IN ('PSGC999SDF','PSGC999SD8');

		UPDATE c
		SET c.DomicileCountry = CASE 
									when c.companycode='PSGR_0001' then 'UK'
									when c.companycode='PSGR120SR0'	then 'UK'
									when c.companycode='PSGR120TR0'	then 'UK'
									when c.companycode='PSGR042SR0'	then 'SINGA'
									when c.companycode='PSGSTAT'	then 'UK'
									when c.companycode='PSGR105AR0'	then 'UK'
									when c.companycode='PSGR119TR0'	then 'SINGA'
									when c.companycode='PSGB016TRA'	then 'SINGA'
									when c.companycode='PSGR284TR0'	then 'EUROP'
									when c.companycode='PSGR051SR0'	then 'SINGA'
									when c.companycode='PSGR099AR0'	then 'UAE'
								END,
		c.DomicileCountryName = CASE 
										when c.companycode='PSGR_0001' then 'UNITED KINGDOM'
										when c.companycode='PSGR120SR0'	then 'UNITED KINGDOM'
										when c.companycode='PSGR120TR0'	then 'UNITED KINGDOM'
										when c.companycode='PSGR042SR0'	then 'SINGAPORE'
										when c.companycode='PSGSTAT'	then 'UNITED KINGDOM'
										when c.companycode='PSGR105AR0'	then 'UNITED KINGDOM'
										when c.companycode='PSGR119TR0'	then 'SINGAPORE'
										when c.companycode='PSGB016TRA'	then 'SINGAPORE'
										when c.companycode='PSGR284TR0'	then 'EUROPE'
										when c.companycode='PSGR051SR0'	then 'SINGAPORE'
										when c.companycode='PSGR099AR0'	then 'UNITED ARAB EMIRATES'
									END
		FROM
		EDW_Staging.premium_sg.company AS C
		WHERE C.CompanyCode IN ('PSGR_0001','PSGR120SR0','PSGR120TR0','PSGR042SR0','PSGSTAT','PSGR105AR0','PSGR119TR0','PSGB016TRA','PSGR284TR0','PSGR051SR0','PSGR099AR0');;


		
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
        SET @vs_user_message = 'Error: Loading premium_sg.company between '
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

