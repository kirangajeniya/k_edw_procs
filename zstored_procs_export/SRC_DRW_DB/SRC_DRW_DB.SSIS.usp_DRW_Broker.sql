-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_Broker


CREATE PROCEDURE SSIS.usp_DRW_Broker
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_DRW_Broker


			07/24/2009 rmotiani
			10/09/2012: Tom Pickrell Add logic for regions and countries other than USA
			12/28/12	rmm			proc template
			01/14/13	tap			add Isle of Wight as a state for SME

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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		
			TRUNCATE TABLE EDW_Staging.dbo.MAP_DRW_BROKER

			INSERT INTO EDW_Staging.dbo.MAP_DRW_BROKER
			SELECT CompanyCode
				  ,CompanyName
				  ,LegalName
				  ,AddressName
				  ,Address
				  ,AddressLine1
				  ,AddressLine2
				  ,AddressLine3
				  ,AddressLine4
				  ,AddressLine5
				  ,DomicileRegion
				  ,DomicileRegionName
				  ,DomicileCountry
				  ,DomicileCountryName
				  ,DomicileState
				  ,DomicileStateName
				  ,PostalCode
				  ,Fortune500
				  ,NAIC
				  ,MarketCapital
				  ,AnnualRevenue
				  ,DunnandBradstreetNumber
				  ,PhoneNumber
				  ,FaxNumber
				  ,SICCode
				  ,Ticker
				  ,AMBestRating
				  ,BrokerFlag
				  ,InsurerFlag
				  ,AssuredFlag
				  ,RSCBrokerFlag
				  ,OriginalBrokerFlag
				  ,CaptiveFlag
				  ,ReassuredFlag
				  ,ParticipantFlag
				  ,RPIIFlag
				  ,RPIIEffectiveFrom
				  ,RPIIEffectiveTo
				  ,ParentDBNumber
				  ,ClaimantFlag
				  ,CLM_AssuredFlag
				  ,CLM_LossBrokerFlag
				  ,PayeeFlag
				  ,SettlementFlag
				  ,TransactionBrokerFlag
				  ,TransactionInsurerFlag
				  ,TransactionAssuredFlag
				  ,SL_Licence_No
				  ,SLA_Number
				  ,TotRevenue
				  ,ULCarrierFlag
				  ,EMailAddress
				  ,Zone
				  ,DRBrokerType
				  ,DRBrokerDesignation
				  ,DRPartnerType
				  ,DRNotForProfitFlag
				  ,Manager
			FROM
			(
			SELECT
			CompanyCode		= 'DRP' + PRODID,
			RowNum			= ROW_NUMBER() OVER (PARTITION BY PRODID ORDER BY LASTUPDATEDATE DESC),
			CompanyName		= prodname,
			LegalName		= prodname,
			AddressName		= LEFT(prodinternalname,180) ,
			Address			= LEFT(prodaddress1 + ', ' + case when prodaddress2 is null then '' else prodaddress2 + ', ' end +  prodcity  + ', ' + prodstate + ' ' + prodzip,42),
			AddressLine1	= LEFT(prodaddress1,200) ,
			AddressLine2	= isnull(LEFT(prodaddress2,200),'Uncoded') ,
			AddressLine3	= prodcity,
			AddressLine4	= 'Uncoded',
			AddressLine5	= 'Uncoded',
			DomicileRegion  = case when COUNTRY = 'Bermuda' then 'CARIB'
								   when COUNTRY = 'Canada' then 'NAMER'
								   when COUNTRY = 'France' then 'EUROP'
								   when COUNTRY = 'Germany' then 'EUROP'
								   when COUNTRY = 'Gibraltar' then 'EUROP'
								   when COUNTRY = 'Ireland' then 'EUROP'
								   when COUNTRY = 'Italy' then 'EUROP'
								   when COUNTRY = 'Luxembourg' then 'EUROP'
								   when COUNTRY = 'Malta' then 'EUROP'
								   when COUNTRY = 'Mexico' then 'CAMER'
								   when COUNTRY = 'Spain' then 'EUROP'
								   when COUNTRY = 'Switzerland' then 'EUROP'
								   when COUNTRY = 'United Kingdom' then 'EUROP'
								   when COUNTRY = 'United States' then 'NAMER'
								   else 'NAMER' end,
			DomicileRegionName = case when COUNTRY = 'Bermuda' then 'CARIBBEAN'
									  when COUNTRY = 'Canada' then 'NORTH AMERICA'
									  when COUNTRY = 'France' then 'EUROPE'
									  when COUNTRY = 'Germany' then 'EUROPE'
									  when COUNTRY = 'Gibraltar' then 'EUROPE'
									  when COUNTRY = 'Ireland' then 'EUROPE'
									  when COUNTRY = 'Italy' then 'EUROPE'
									  when COUNTRY = 'Luxembourg' then 'EUROPE'
									  when COUNTRY = 'Malta' then 'EUROPE'
									  when COUNTRY = 'Mexico' then 'CENTRAL AMERICA'
									  when COUNTRY = 'Spain' then 'EUROPE'
									  when COUNTRY = 'Switzerland' then 'EUROPE'
									  when COUNTRY = 'United Kingdom' then 'EUROPE'
									  when COUNTRY = 'United States' then 'NORTH AMERICA'
									  else 'NORTH AMERICA' end,
			DomicileCountry = case when COUNTRY = 'Bermuda' then 'BERMU'
								   when COUNTRY = 'Canada' then 'CANAD'
								   when COUNTRY = 'France' then 'FRANC'
								   when COUNTRY = 'Germany' then 'GERMA'
								   when COUNTRY = 'Gibraltar' then 'GIBRA'
								   when COUNTRY = 'Ireland' then 'IRE'
								   when COUNTRY = 'Italy' then 'ITALY'
								   when COUNTRY = 'Luxembourg' then 'LUXEM'
								   when COUNTRY = 'Malta' then 'MALTA'
								   when COUNTRY = 'Mexico' then 'MEXIC'
								   when COUNTRY = 'Spain' then 'SPAIN'
								   when COUNTRY = 'Switzerland' then 'SWITZ'
								   when COUNTRY = 'United Kingdom' then 'UK'
								   when COUNTRY = 'United States' then 'USA'
								   else 'USA' end,
			DomicileCountryName = case when COUNTRY = 'Bermuda' then 'BERMUDA'
									   when COUNTRY = 'Canada' then 'CANADA'
									   when COUNTRY = 'France' then 'FRANCE'
									   when COUNTRY = 'Germany' then 'GERMANY'
									   when COUNTRY = 'Gibraltar' then 'GIBRALTAR'
									   when COUNTRY = 'Ireland' then 'IRELAND'
									   when COUNTRY = 'Italy' then 'ITALY'
									   when COUNTRY = 'Luxembourg' then 'LUXEMBOURG'
									   when COUNTRY = 'Malta' then 'MALTA'
									   when COUNTRY = 'Mexico' then 'MEXICO'
									   when COUNTRY = 'Spain' then 'SPAIN'
									   when COUNTRY = 'Switzerland' then 'SWITZERLAND'
									   when COUNTRY = 'United Kingdom' then 'UNITED KINGDOM'
									   when COUNTRY = 'United States' then 'UNITED STATES OF AMERICA'
									   else 'UNITED STATES OF AMERICA' end,
            DomicileState = case when prodstate = 'England' then 'UKENG'
                                 when prodstate = 'Scotland' then 'UKSCO'
                                 when prodstate = 'Guernsey' then 'UKGU'
                                 when prodstate = 'Isle of Man' then 'UKIM'
                                 when prodstate = 'Isle of Wight' then 'UKIW'
                                 when prodstate = 'Jersey' then 'UKJE'
                                 when prodstate = 'Northern Ireland' then 'UKNI'
                                 when prodstate = 'Wales' then 'UKWA'
                                 when prodstate = 'QC' then 'QB'
                                 else LEFT(prodstate,10) end ,
			DomicileStateName		= CONVERT(VARCHAR(50), '') ,
			PostalCode				= prodzip,
			Fortune500				= 'Uncoded',
			NAIC					= 'Uncoded',
			MarketCapital			= 'Uncoded',
			AnnualRevenue			= 'Uncoded',
			DunnandBradstreetNumber	= 'Uncoded',
			PhoneNumber				= isnull(prodphone,'Uncoded'),
			FaxNumber				= isnull(prodfax,'Uncoded'),
			SICCode					= 'Uncoded',
			Ticker					= 'Uncoded',
			AMBestRating			= 'Uncoded',
			BrokerFlag				= 'Y',
			InsurerFlag				= 'N',
			AssuredFlag				= 'N',
			RSCBrokerFlag			= 'N',
			OriginalBrokerFlag		= 'N',
			CaptiveFlag				= 'N',
			ReassuredFlag			= 'N',
			ParticipantFlag			= 'N',
			RPIIFlag				= 'N',
			RPIIEffectiveFrom		= '01/01/1900',
			RPIIEffectiveTo			= '01/01/1900',
			ParentDBNumber			= '-9999',
			ClaimantFlag			= 'N',
			CLM_AssuredFlag			= 'N',
			CLM_LossBrokerFlag		= 'N',
			PayeeFlag				= 'Y',
			SettlementFlag			= 'N',
			TransactionBrokerFlag	= 'Y', 
			TransactionInsurerFlag	= 'N',
			TransactionAssuredFlag	= 'N',
			SL_Licence_No			= 'Uncoded',
			SLA_Number				= 'Uncoded',
			TotRevenue				= 'Uncoded',
			ULCarrierFlag			= 'N',
			EMailAddress			= isnull(prodemail,'Uncoded'),
			Zone					= isnull(z.BrokerZone,'Uncoded'),
			DRBrokerType			= isnull(prodtype,'Uncoded'),
			DRBrokerDesignation		= isnull(prod_dist_designation,'Uncoded'),
			DRPartnerType			= isnull(partner_type,'Uncoded'),
			DRNotForProfitFlag		= 'Uncoded',
			Manager					= ISNULL(prod.MANAGER, 'Uncoded')
			 from 
			SRC_DRW_DB.dbo.V_EDW_PRODUCER_FULL_WITH_CDC prod
			left outer join EDW_Staging.dbo.MAP_BROKER_ZONE z on
			z.DomicileState = prod.prodstate

			)v
			WHERE RowNum=1


			-- CLEANUP
			update EDW_Staging.dbo.MAP_DRW_BROKER
            SET     domicilestate = 'MISC'
            WHERE   domicilestate IS NULL
                    OR domicilestate NOT IN (
                    SELECT  RISK_LOC_ST_CD collate database_default
                    FROM    EDW_PREPROD.dbo.ATT_RISK_LOC_ST
                    WHERE	END_DATE = '12/31/9999')

            UPDATE  EDW_Staging.dbo.MAP_DRW_BROKER
            SET     domicilestatename = ds.BE_NAME
            FROM    EDW_Staging.dbo.MAP_DRW_BROKER dra
                    INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_ST ds ON
						dra.domicilestate = ds.RISK_LOC_ST_CD collate database_default and ds.END_DATE = '12/31/9999'

			-- map_drw_broker
			-- update based upon revised mappings at city level
			update EDW_Staging.dbo.MAP_DRW_BROKER
			set Zone = bzc.ProductionRegion
			from EDW_Staging.dbo.MAP_DRW_BROKER tc
			inner join 
			edw_staging.dbo.map_broker_zone_city bzc
			on bzc.brokerstate = tc.DomicileStateName
			and bzc.brokeraddressline3 = tc.AddressLine3


			if exists (select * from EDW_Staging.dbo.sysobjects where name = 'MAP_DRW_BROKER_CHECK')
			drop table edw_staging.dbo.MAP_DRW_BROKER_CHECK

			select * 
			into edw_staging.dbo.MAP_DRW_BROKER_CHECK
			from EDW_Staging.dbo.MAP_DRW_BROKER
			where CompanyCode	in (select companycode from EDW_Staging.dbo.MAP_DRW_BRKR_KEY_DELTA)
			or companycode collate database_default not in ( select brkr_cd from EDW_Staging.dbo.MAP_DRW_BRKR_KEY)



			INSERT INTO EDW_Staging.dbo.STG_CBE_Company
					   ([CompanyCode]
					   ,[CompanyName]
					   ,[LegalName]
					   ,[AddressName]
					   ,[Address]
					   ,[AddressLine1]
					   ,[AddressLine2]
					   ,[AddressLine3]
					   ,[AddressLine4]
					   ,[AddressLine5]
					   ,[DomicileRegion]
					   ,[DomicileRegionName]
					   ,[DomicileCountry]
					   ,[DomicileCountryName]
					   ,[DomicileState]
					   ,[DomicileStateName]
					   ,[PostalCode]
					   ,[Fortune500]
					   ,[NAIC]
					   ,[MarketCapital]
					   ,[AnnualRevenue]
					   ,[DunnandBradstreetNumber]
					   ,[PhoneNumber]
					   ,[FaxNumber]
					   ,[SICCode]
					   ,[Ticker]
					   ,[AMBestRating]
					   ,[BrokerFlag]
					   ,[InsurerFlag]
					   ,[AssuredFlag]
					   ,[RSCBrokerFlag]
					   ,[OriginalBrokerFlag]
					   ,[CaptiveFlag]
					   ,[ReassuredFlag]
					   ,[ParticipantFlag]
					   ,[RPIIFlag]
					   ,[RPIIEffectiveFrom]
					   ,[RPIIEffectiveTo]
					   ,[ParentDBNumber]
					   ,[ClaimantFlag]
					   ,[CLM_AssuredFlag]
					   ,[CLM_LossBrokerFlag]
					   ,[PayeeFlag]
					   ,[SettlementFlag]
					   ,[TransactionBrokerFlag]
					   ,[TransactionInsurerFlag]
					   ,[TransactionAssuredFlag]
					   ,[SL_Licence_No]
					   ,[SLA_Number]
					   ,[TotRevenue]
					   ,[ULCarrierFlag]
					   ,[EMailAddress]
					   ,[Zone]
			,DRBrokerType
			,DRBrokerDesignation
			,DRPartnerType		
			,DRNotForProfitFlag
			)
			select 
			[CompanyCode]
					   ,[CompanyName]
					   ,[LegalName]
					   ,[AddressName]
					   ,[Address]
					   ,[AddressLine1]
					   ,[AddressLine2]
					   ,[AddressLine3]
					   ,[AddressLine4]
					   ,[AddressLine5]
					   ,[DomicileRegion]
					   ,[DomicileRegionName]
					   ,[DomicileCountry]
					   ,[DomicileCountryName]
					   ,[DomicileState]
					   ,[DomicileStateName]
					   ,[PostalCode]
					   ,[Fortune500]
					   ,[NAIC]
					   ,[MarketCapital]
					   ,[AnnualRevenue]
					   ,[DunnandBradstreetNumber]
					   ,[PhoneNumber]
					   ,[FaxNumber]
					   ,[SICCode]
					   ,[Ticker]
					   ,[AMBestRating]
					   ,[BrokerFlag]
					   ,[InsurerFlag]
					   ,[AssuredFlag]
					   ,[RSCBrokerFlag]
					   ,[OriginalBrokerFlag]
					   ,[CaptiveFlag]
					   ,[ReassuredFlag]
					   ,[ParticipantFlag]
					   ,[RPIIFlag]
					   ,[RPIIEffectiveFrom]
					   ,[RPIIEffectiveTo]
					   ,[ParentDBNumber]
					   ,[ClaimantFlag]
					   ,[CLM_AssuredFlag]
					   ,[CLM_LossBrokerFlag]
					   ,[PayeeFlag]
					   ,[SettlementFlag]
					   ,[TransactionBrokerFlag]
					   ,[TransactionInsurerFlag]
					   ,[TransactionAssuredFlag]
					   ,[SL_Licence_No]
					   ,[SLA_Number]
					   ,[TotRevenue]
					   ,[ULCarrierFlag]
					   ,[EMailAddress]
					   ,[Zone]
			,DRBrokerType
			,DRBrokerDesignation
			,DRPartnerType		
			,DRNotForProfitFlag
			from edw_staging.dbo.MAP_DRW_BROKER_CHECK
			where companycode not in (select companycode from EDW_Staging.dbo.STG_CBE_Company)

			-- broker type
			update edw_staging.dbo.STG_CBE_Company
			set DRBrokerType = ty.BrokerType
			from edw_staging.dbo.STG_CBE_Company co
			inner join edw_staging.dbo.MAP_CRM_Broker_Types ty
			on companycode = broker_code


						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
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
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	


