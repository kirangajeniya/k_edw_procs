-- Database: EDW_Staging
-- Schema: premium_au
-- Procedure: usp_load_company


CREATE PROCEDURE   premium_au.usp_load_company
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
		
		TRUNCATE TABLE EDW_Staging.premium_au.company;

---Brokers
INSERT INTO [premium_au].[company]
           (CompanyCode ,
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
			BrokerType)
SELECT DISTINCT 'PAU' + acno ,
            agt.fname + agt.name ,
            agt.name ,
            agt.addr1 + agt.addr2 + agt.addr3 + agt.addr4 ,
            agt.addr1 ,
            agt.addr2 ,
            agt.addr3 ,
            agt.addr4 ,
            ISNULL(aw_c.CodeValue,'AUSTR') ,
            ISNULL(aw_c.Description,'AUSTRALIA') ,
            agt.postcd ,
            agt.reg ,
            agt.phone ,
            agt.fax ,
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
			agt.clicod,
			bt.description as brokertype
    FROM      AW_SRC.premium_australia.xmm600 Agt
            INNER JOIN AW_SRC.premium_australia.uwm100 pol ON Agt.acno = pol.agent
			LEFT JOIN DM_DataStandard.dbo.DirectGD8Mapping bt ON bt.Broker_Type_Code = Agt.clicod COLLATE DATABASE_DEFAULT
			LEFT JOIN AW_SRC.premium_australia.xmm011 AS x2 ON x2.cntry = Agt.cntry
            LEFT JOIN DM_DataStandard.premium.CountryMap AS cm ON cm.PremiumCountryCode = x2.cntry
            LEFT JOIN DM_DataStandard.dbo.Country AS aw_c ON aw_c.CodeValue = cm.CountryCode
			
-- Assured
-- Merge to existing data as an entity could be flagged as broker and assured
        MERGE EDW_Staging.premium_au.company AS target
        USING
            ( 
			SELECT DISTINCT a.acno + '_' + a.name COLLATE SQL_Latin1_General_CP1251_CI_AS AS acno,a.fname,a.name,a.addr1,a.addr2,a.addr3,a.addr4,a.postcd,a.reg,a.phone,a.fax,a.CodeValue,a.Description FROM 
			(SELECT RTRIM(LTRIM(p.insref)) AS acno ,
                    RTRIM(LTRIM(p.name1)) AS name ,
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
            FROM    AW_SRC.premium_australia.uwm100 p
                    LEFT JOIN AW_SRC.premium_australia.xmm600 i ON i.acno = p.insref
					LEFT JOIN AW_SRC.premium_australia.xmm011 AS x2 ON x2.cntry = i.cntry
                    LEFT JOIN DM_DataStandard.premium.CountryMap AS cm ON cm.PremiumCountryCode = x2.cntry
                    LEFT JOIN DM_DataStandard.dbo.Country AS aw_c ON aw_c.CodeValue = cm.CountryCode

            WHERE   1=1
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
            VALUES ( 'PAU' + source.acno ,
                     source.name ,
                     source.name ,
                     source.addr1 + source.addr2 + source.addr3 + source.addr4 ,
                     source.addr1 ,
                     source.addr2 ,
                     source.addr3 ,
                     source.addr4 ,
                     ISNULL(source.CodeValue,'AUSTR') ,
                     ISNULL(source.Description,'AUSTRALIA') ,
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
 
--update default values
UPDATE c
SET Address	=isnull(c.AddressName,'Uncoded')
    ,AddressLine5 = ISNULL(AddressLine5,'Uncoded')
	,DomicileRegion	=isnull(c.DomicileRegion,'ASIA')
	,DomicileRegionName	=isnull(c.DomicileRegionName,'ASIA')
	,DomicileCountry	=isnull(c.DomicileCountry,'AUSTR')
	,DomicileCountryName	=isnull(c.DomicileCountryName,'AUSTRALIA')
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
FROM EDW_Staging.premium_au.company AS c;

		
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
        SET @vs_user_message = 'Error: Loading premium_au.company between '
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

