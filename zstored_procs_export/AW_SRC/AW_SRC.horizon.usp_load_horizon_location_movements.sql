-- Database: AW_SRC
-- Schema: horizon
-- Procedure: usp_load_horizon_location_movements


CREATE PROCEDURE horizon.usp_load_horizon_location_movements
AS

	/*****************************************************************************
	**		Name:	horizon.usp_load_horizon_location_movements
	**		Desc:	MERGES AW_STG Horizon location data into AW_SRC to retain movements.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  03/03/2016  Robert Mc Gonigle  Initial creation.
	**                                   AccuRev 1936. INC0264732, CCB #6302.
	**	  04/07/2016  Robert Mc Gonigle  Performance enhancements.
	**                                   AccuRev 2064. INC0275916, CCB #6606.
  **		05/05/2016	Robert Mc Gonigle  fx_period_date should always be the accounting_period_date.
  **                                   AccuRev 2102. INC0277394, CCB #6655.	
	******************************************************************************/
	
    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50) ,
        @transactionDate DATETIME ,
        @accountingPeriodDate DATETIME

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP


    SET @transactionDate = DATEADD(DAY, DATEDIFF(DAY, 0, @v_process_start_datetime), 0)
    SELECT @accountingPeriodDate = mt.K1PERIOD_OF_TIME
    FROM EDW_PREPROD.dbo.MAP_TIME mt
    WHERE @transactionDate BETWEEN mt.K2PERIOD_OF_TIME AND DATEADD(ss, -1, mt.K2PERIOD_OF_TIME_1)
            

    BEGIN

        BEGIN TRY 

            BEGIN TRANSACTION 		

	  -- Create a global (##) temporary table to hold the output of the merge
    IF EXISTS (SELECT *  
         FROM   TEMPDB.DBO.SYSOBJECTS  
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_horizon_location_movements_merge_output'))  
      DROP TABLE ##temp_horizon_location_movements_merge_output
    
    CREATE TABLE ##temp_horizon_location_movements_merge_output (
      MergeAction           VARCHAR (10)   NULL,
	    [RiskID] [NVARCHAR](50) NULL,
	    [LocationID] [VARCHAR](60) NULL,
	    [ClientName] [NVARCHAR](150) NULL,
	    [ExpiryDate] [DATETIME] NULL,
	    [InceptionDate] [DATETIME] NULL,
	    [TargetRisk] [CHAR](1) NULL,
	    [NoOfLocations] [INT] NULL,
	    [Description] [NVARCHAR](500) NULL,
	    [Country] [NVARCHAR](10) NULL,
	    [CrestaZone] [NVARCHAR](250) NULL,
	    [ZipCode] [NVARCHAR](50) NULL,
	    [Lat] [DECIMAL](10, 6) NULL,
	    [Long] [DECIMAL](10, 6) NULL,
	    [BuildingSumInsured] [BIGINT] NULL,
	    [Contents] [BIGINT] NULL,
	    [Stocks] [BIGINT] NULL,
	    [Other] [BIGINT] NULL,
	    [PDTotal] [BIGINT] NULL,
	    [GrossProfit] [BIGINT] NULL,
	    [AICOW] [BIGINT] NULL,
	    [BIOther] [BIGINT] NULL,
	    [BITotal] [BIGINT] NULL,
	    [TotalSumInsured] [BIGINT] NULL,
	    [IntemnityPeriod] [DECIMAL](10, 2) NULL,
	    [EMLPD] [DECIMAL](10, 2) NULL,
	    [EMLBI] [DECIMAL](10, 2) NULL,
	    [Construction] [NVARCHAR](50) NULL,
	    [RMSConstruction] [NVARCHAR](50) NULL,
	    [YearBuilt] [INT] NULL,
	    [NoOfFloors] [INT] NULL,
	    [FireProtection] [NVARCHAR](50) NULL,
	    [SpotFACPurchased] [CHAR](1) NULL,
	    [EarthquakeCoverage] [CHAR](1) NULL,
	    [FloodCoverage] [CHAR](1) NULL,
	    [WindstormCoverage] [CHAR](1) NULL,
	    [NLEPD] [DECIMAL](10, 2) NULL,
	    [NLEBI] [DECIMAL](10, 2) NULL,
	    [TradeGroup] [NVARCHAR](50) NULL,
	    [AcceptanceCategory] [NVARCHAR](50) NULL,
	    [Active] [BIT] NULL,
	    [CreatedBy] [NVARCHAR](50) NULL,
	    [CreatedDate] [DATETIME] NULL,
	    [ModifiedBy] [NVARCHAR](50) NULL,
	    [ModifiedDate] [DATETIME] NULL,
	    [EMLCalculated] [DECIMAL](28, 6) NULL,
	    [NLECalculated] [DECIMAL](28, 6) NULL,
	    [Address] [NVARCHAR](2500) NULL,
	    [DICDIL] [CHAR](1) NULL,
	    [GeocodeAccuracy] [NVARCHAR](50) NULL,
	    [EarthQuake] [NVARCHAR](10) NULL,
	    [Volcano] [NVARCHAR](10) NULL,
	    [TropicalCyclone] [NVARCHAR](10) NULL,
	    [ExtraTropicalStorm] [NVARCHAR](10) NULL,
	    [Tornado] [NVARCHAR](10) NULL,
	    [HailStorm] [NVARCHAR](10) NULL,
	    [Lightning] [NVARCHAR](10) NULL,
	    [StormSurge] [NVARCHAR](10) NULL,
	    [Wildfire] [NVARCHAR](10) NULL,
	    [Tsunami] [NVARCHAR](10) NULL,
	    [FlashFlood] [NVARCHAR](10) NULL,
	    [RiverFlood] [NVARCHAR](10) NULL,
	    [Popuulation] [NVARCHAR](10) NULL,
	    [Elevation] [NVARCHAR](10) NULL,
	    [EMLBlockCode] [NVARCHAR](150) NULL,
	    [Occupancy] [NVARCHAR](150) NULL,
	    [LocationCurrency] [NVARCHAR](10) NULL,
	    PremiumAmount decimal(28,6) NULL,
      EffectiveDate datetime NULL,  -- endorsement date
      SumInsuredNetFac decimal(28,6) NULL,
      PremiumNetFac decimal(28,6) NULL,      
    --housekeeping fields
	    --raw_location_movement_key INT NULL ,
	    --transaction_date int NULL,
	    --accounting_period_date smallint NULL,
	    --create_reversal_flag bit NULL,
	    --is_reversal bit NULL,
	    --reversal_of int NULL,
	    --reversal_datetime date NULL,
	    --insert_datetime datetime NULL,
	    --modify_datetime datetime NULL,
	    --start_datetime datetime NULL ,
	    --end_datetime datetime NULL ,
	    hash_value nvarchar(32) NULL,
    )
    				
  MERGE AW_SRC.horizon.horizon_location_movements dest
	USING --AW_STG.horizon.vw_horizon_locations
                ( SELECT    RiskID ,
                            LocationID ,
                            ClientName ,
                            ExpiryDate ,
                            InceptionDate ,
                            TargetRisk ,
                            NoOfLocations ,
                            Description ,
                            Country ,
                            CrestaZone ,
                            ZipCode ,
                            Lat ,
                            Long ,
                            BuildingSumInsured ,
                            Contents ,
                            Stocks ,
                            Other ,
                            PDTotal ,
                            GrossProfit ,
                            AICOW ,
                            BIOther ,
                            BITotal ,
                            TotalSumInsured ,
                            IntemnityPeriod ,
                            EMLPD ,
                            EMLBI ,
                            Construction ,
                            RMSConstruction ,
                            YearBuilt ,
                            NoOfFloors ,
                            FireProtection ,
                            SpotFACPurchased ,
                            EarthquakeCoverage ,
                            FloodCoverage ,
                            WindstormCoverage ,
                            NLEPD ,
                            NLEBI ,
                            TradeGroup ,
                            AcceptanceCategory ,
                            Active ,
                            CreatedBy ,
                            CreatedDate ,
                            ModifiedBy ,
                            ModifiedDate ,
                            EMLCalculated ,
                            NLECalculated ,
                            Address ,
                            DICDIL ,
                            GeocodeAccuracy ,
                            EarthQuake ,
                            Volcano ,
                            TropicalCyclone ,
                            ExtraTropicalStorm ,
                            Tornado ,
                            HailStorm ,
                            Lightning ,
                            StormSurge ,
                            Wildfire ,
                            Tsunami ,
                            FlashFlood ,
                            RiverFlood ,
                            Popuulation ,
                            Elevation ,
                            EMLBlockCode ,
                            Occupancy ,
                            LocationCurrency ,
                            PremiumAmount ,
                            EffectiveDate ,
                            SumInsuredNetFac ,
                            PremiumNetFac ,
                            SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                                              ( ISNULL(RTRIM(RiskID),'')
                                                              + ISNULL(RTRIM(LocationID),'')
                                                              + ISNULL(RTRIM(ClientName),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),ExpiryDate,112)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),InceptionDate,112)),'')
                                                              + ISNULL(RTRIM(TargetRisk),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),NoOfLocations)),'')
                                                              + ISNULL(RTRIM(Description),'')
                                                              + ISNULL(RTRIM(Country),'')
                                                              + ISNULL(RTRIM(CrestaZone),'')
                                                              + ISNULL(RTRIM(ZipCode),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(20),Lat)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(20),Long)),'')
                                                              + ISNULL(RTRIM(BuildingSumInsured),'')
                                                              + ISNULL(RTRIM(Contents),'')
                                                              + ISNULL(RTRIM(Stocks),'')
                                                              + ISNULL(RTRIM(Other),'')
                                                              + ISNULL(RTRIM(PDTotal),'')
                                                              + ISNULL(RTRIM(GrossProfit),'')
                                                              + ISNULL(RTRIM(AICOW),'')
                                                              + ISNULL(RTRIM(BIOther),'')
                                                              + ISNULL(RTRIM(BITotal),'')
                                                              + ISNULL(RTRIM(TotalSumInsured),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),IntemnityPeriod)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),EMLPD)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),EMLBI)),'')
                                                              + ISNULL(RTRIM(Construction),'')
                                                              + ISNULL(RTRIM(RMSConstruction),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),YearBuilt)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),NoOfFloors)),'')
                                                              + ISNULL(RTRIM(FireProtection),'')
                                                              + ISNULL(RTRIM(SpotFACPurchased),'')
                                                              + ISNULL(RTRIM(EarthquakeCoverage),'')
                                                              + ISNULL(RTRIM(FloodCoverage),'')
                                                              + ISNULL(RTRIM(WindstormCoverage),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),NLEPD)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),NLEBI)),'')
                                                              + ISNULL(RTRIM(TradeGroup),'')
                                                              + ISNULL(RTRIM(AcceptanceCategory),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(1),Active)),'')
                                                              + ISNULL(RTRIM(CreatedBy),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),CreatedDate,112)),'')
                                                              + ISNULL(RTRIM(ModifiedBy),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),ModifiedDate,112)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(28),EMLCalculated)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(28),NLECalculated)),'')
                                                              + ISNULL(RTRIM(Address),'')
                                                              + ISNULL(RTRIM(DICDIL),'')
                                                              + ISNULL(RTRIM(GeocodeAccuracy),'')
                                                              + ISNULL(RTRIM(EarthQuake),'')
                                                              + ISNULL(RTRIM(Volcano),'')
                                                              + ISNULL(RTRIM(TropicalCyclone),'')
                                                              + ISNULL(RTRIM(ExtraTropicalStorm),'')
                                                              + ISNULL(RTRIM(Tornado),'')
                                                              + ISNULL(RTRIM(HailStorm),'')
                                                              + ISNULL(RTRIM(Lightning),'')
                                                              + ISNULL(RTRIM(StormSurge),'')
                                                              + ISNULL(RTRIM(Wildfire),'')
                                                              + ISNULL(RTRIM(Tsunami),'')
                                                              + ISNULL(RTRIM(FlashFlood),'')
                                                              + ISNULL(RTRIM(RiverFlood),'')
                                                              + ISNULL(RTRIM(Popuulation),'')
                                                              + ISNULL(RTRIM(Elevation),'')
                                                              + ISNULL(RTRIM(EMLBlockCode),'')
                                                              + ISNULL(RTRIM(Occupancy),'')
                                                              + ISNULL(RTRIM(LocationCurrency),'')                                                              
                                                              + ISNULL(RTRIM(CONVERT(varchar(28),PremiumAmount)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),EffectiveDate,112)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(28),SumInsuredNetFac)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(28),PremiumNetFac)),'')
                                         ))), 3,
                                      32) AS hash_value
                  FROM AW_STG.horizon.horizon_locations
                ) AS src
            ON dest.LocationID = src.LocationID
            AND is_reversal = 0 AND end_datetime IS NULL
            WHEN NOT MATCHED 
                THEN INSERT (
                              RiskID ,
                              LocationID ,
                              ClientName ,
                              ExpiryDate ,
                              InceptionDate ,
                              TargetRisk ,
                              NoOfLocations ,
                              Description ,
                              Country ,
                              CrestaZone ,
                              ZipCode ,
                              Lat ,
                              Long ,
                              BuildingSumInsured ,
                              Contents ,
                              Stocks ,
                              Other ,
                              PDTotal ,
                              GrossProfit ,
                              AICOW ,
                              BIOther ,
                              BITotal ,
                              TotalSumInsured ,
                              IntemnityPeriod ,
                              EMLPD ,
                              EMLBI ,
                              Construction ,
                              RMSConstruction ,
                              YearBuilt ,
                              NoOfFloors ,
                              FireProtection ,
                              SpotFACPurchased ,
                              EarthquakeCoverage ,
                              FloodCoverage ,
                              WindstormCoverage ,
                              NLEPD ,
                              NLEBI ,
                              TradeGroup ,
                              AcceptanceCategory ,
                              Active ,
                              CreatedBy ,
                              CreatedDate ,
                              ModifiedBy ,
                              ModifiedDate ,
                              EMLCalculated ,
                              NLECalculated ,
                              Address ,
                              DICDIL ,
                              GeocodeAccuracy ,
                              EarthQuake ,
                              Volcano ,
                              TropicalCyclone ,
                              ExtraTropicalStorm ,
                              Tornado ,
                              HailStorm ,
                              Lightning ,
                              StormSurge ,
                              Wildfire ,
                              Tsunami ,
                              FlashFlood ,
                              RiverFlood ,
                              Popuulation ,
                              Elevation ,
                              EMLBlockCode ,
                              Occupancy ,
                              LocationCurrency ,
                              PremiumAmount ,
                              EffectiveDate ,
                              SumInsuredNetFac ,
                              PremiumNetFac ,
                              --housekeeping fields
                         	    --raw_location_movement_key ,
	                            transaction_date ,
	                            accounting_period_date ,
	                            fx_period_date ,
	                            create_reversal_flag ,
	                            is_reversal ,
	                            reversal_of ,
	                            reversal_datetime ,
	                            insert_datetime ,
	                            modify_datetime ,
	                            start_datetime ,
	                            end_datetime ,
	                            hash_value
		                    )
                    VALUES  ( src.RiskID ,
                              src.LocationID ,
                              src.ClientName ,
                              src.ExpiryDate ,
                              src.InceptionDate ,
                              src.TargetRisk ,
                              src.NoOfLocations ,
                              src.Description ,
                              src.Country ,
                              src.CrestaZone ,
                              src.ZipCode ,
                              src.Lat ,
                              src.Long ,
                              src.BuildingSumInsured ,
                              src.Contents ,
                              src.Stocks ,
                              src.Other ,
                              src.PDTotal ,
                              src.GrossProfit ,
                              src.AICOW ,
                              src.BIOther ,
                              src.BITotal ,
                              src.TotalSumInsured ,
                              src.IntemnityPeriod ,
                              src.EMLPD ,
                              src.EMLBI ,
                              src.Construction ,
                              src.RMSConstruction ,
                              src.YearBuilt ,
                              src.NoOfFloors ,
                              src.FireProtection ,
                              src.SpotFACPurchased ,
                              src.EarthquakeCoverage ,
                              src.FloodCoverage ,
                              src.WindstormCoverage ,
                              src.NLEPD ,
                              src.NLEBI ,
                              src.TradeGroup ,
                              src.AcceptanceCategory ,
                              src.Active ,
                              src.CreatedBy ,
                              src.CreatedDate ,
                              src.ModifiedBy ,
                              src.ModifiedDate ,
                              src.EMLCalculated ,
                              src.NLECalculated ,
                              src.Address ,
                              src.DICDIL ,
                              src.GeocodeAccuracy ,
                              src.EarthQuake ,
                              src.Volcano ,
                              src.TropicalCyclone ,
                              src.ExtraTropicalStorm ,
                              src.Tornado ,
                              src.HailStorm ,
                              src.Lightning ,
                              src.StormSurge ,
                              src.Wildfire ,
                              src.Tsunami ,
                              src.FlashFlood ,
                              src.RiverFlood ,
                              src.Popuulation ,
                              src.Elevation ,
                              src.EMLBlockCode ,
                              src.Occupancy ,
                              src.LocationCurrency ,
                              src.PremiumAmount ,
                              src.EffectiveDate ,
                              src.SumInsuredNetFac ,
                              src.PremiumNetFac ,
                              --housekeeping fields
--                         	    raw_location_movement_key ,
                              @transactionDate ,
                              @accountingPeriodDate ,
                              --ISNULL((NULLIF(src.EffectiveDate, CAST('1900-01-01 00:00:00.000' AS DATETIME))), @transactionDate) ,  --fx_period_date
                              @accountingPeriodDate ,  --fx_period_date
	                            0 , --create_reversal_flag ,
	                            0 , --is_reversal ,
	                            NULL , --reversal_of ,
	                            NULL , --reversal_datetime ,
	                            @v_process_start_datetime , --insert_datetime ,
	                            NULL , --modify_datetime ,
	                            @v_process_start_datetime , --start_datetime ,
	                            NULL , --end_datetime ,
                              src.hash_value
                            )
            WHEN MATCHED AND ISNULL(dest.hash_value, '0') != src.hash_value
                THEN UPDATE  -- mark the existing record (that has now changed) as expired, and for reversal
                    SET     create_reversal_flag = 1 ,
                            is_reversal = 0 ,
                            reversal_of = NULL ,
                            reversal_datetime = NULL ,
                            --@v_process_start_datetime , --insert_datetime ,
                            modify_datetime = @v_process_start_datetime , --modify_datetime ,
                            --@v_process_start_datetime , --start_datetime ,
                            end_datetime = @v_process_start_datetime

            OUTPUT $Action Action_Out,
             							  src.RiskID ,
                            src.LocationID ,
                            src.ClientName ,
                            src.ExpiryDate ,
                            src.InceptionDate ,
                            src.TargetRisk ,
                            src.NoOfLocations ,
                            src.Description ,
                            src.Country ,
                            src.CrestaZone ,
                            src.ZipCode ,
                            src.Lat ,
                            src.Long ,
                            src.BuildingSumInsured ,
                            src.Contents ,
                            src.Stocks ,
                            src.Other ,
                            src.PDTotal ,
                            src.GrossProfit ,
                            src.AICOW ,
                            src.BIOther ,
                            src.BITotal ,
                            src.TotalSumInsured ,
                            src.IntemnityPeriod ,
                            src.EMLPD ,
                            src.EMLBI ,
                            src.Construction ,
                            src.RMSConstruction ,
                            src.YearBuilt ,
                            src.NoOfFloors ,
                            src.FireProtection ,
                            src.SpotFACPurchased ,
                            src.EarthquakeCoverage ,
                            src.FloodCoverage ,
                            src.WindstormCoverage ,
                            src.NLEPD ,
                            src.NLEBI ,
                            src.TradeGroup ,
                            src.AcceptanceCategory ,
                            src.Active ,
                            src.CreatedBy ,
                            src.CreatedDate ,
                            src.ModifiedBy ,
                            src.ModifiedDate ,
                            src.EMLCalculated ,
                            src.NLECalculated ,
                            src.Address ,
                            src.DICDIL ,
                            src.GeocodeAccuracy ,
                            src.EarthQuake ,
                            src.Volcano ,
                            src.TropicalCyclone ,
                            src.ExtraTropicalStorm ,
                            src.Tornado ,
                            src.HailStorm ,
                            src.Lightning ,
                            src.StormSurge ,
                            src.Wildfire ,
                            src.Tsunami ,
                            src.FlashFlood ,
                            src.RiverFlood ,
                            src.Popuulation ,
                            src.Elevation ,
                            src.EMLBlockCode ,
                            src.Occupancy ,
                            src.LocationCurrency ,
                            src.PremiumAmount ,
                            src.EffectiveDate ,
                            src.SumInsuredNetFac ,
                            src.PremiumNetFac ,
                            src.hash_value
            INTO ##temp_horizon_location_movements_merge_output;

            -- For performance reasons, the getting the accounting period for fx_period_date
            -- cannot go in the MERGE, so we update the records we just inserted here
            UPDATE hlm
            SET hlm.fx_period_date = mt.K1PERIOD_OF_TIME
            FROM AW_SRC.horizon.horizon_location_movements hlm
            JOIN EDW_PREPROD.dbo.MAP_TIME mt
            ON hlm.fx_period_date BETWEEN mt.K2PERIOD_OF_TIME AND DATEADD(ss, -1, mt.K2PERIOD_OF_TIME_1)
            WHERE insert_datetime = @v_process_start_datetime  

             -- Insert the updated record
             INSERT INTO AW_SRC.horizon.horizon_location_movements (
                              RiskID ,
                              LocationID ,
                              ClientName ,
                              ExpiryDate ,
                              InceptionDate ,
                              TargetRisk ,
                              NoOfLocations ,
                              Description ,
                              Country ,
                              CrestaZone ,
                              ZipCode ,
                              Lat ,
                              Long ,
                              BuildingSumInsured ,
                              Contents ,
                              Stocks ,
                              Other ,
                              PDTotal ,
                              GrossProfit ,
                              AICOW ,
                              BIOther ,
                              BITotal ,
                              TotalSumInsured ,
                              IntemnityPeriod ,
                              EMLPD ,
                              EMLBI ,
                              Construction ,
                              RMSConstruction ,
                              YearBuilt ,
                              NoOfFloors ,
                              FireProtection ,
                              SpotFACPurchased ,
                              EarthquakeCoverage ,
                              FloodCoverage ,
                              WindstormCoverage ,
                              NLEPD ,
                              NLEBI ,
                              TradeGroup ,
                              AcceptanceCategory ,
                              Active ,
                              CreatedBy ,
                              CreatedDate ,
                              ModifiedBy ,
                              ModifiedDate ,
                              EMLCalculated ,
                              NLECalculated ,
                              Address ,
                              DICDIL ,
                              GeocodeAccuracy ,
                              EarthQuake ,
                              Volcano ,
                              TropicalCyclone ,
                              ExtraTropicalStorm ,
                              Tornado ,
                              HailStorm ,
                              Lightning ,
                              StormSurge ,
                              Wildfire ,
                              Tsunami ,
                              FlashFlood ,
                              RiverFlood ,
                              Popuulation ,
                              Elevation ,
                              EMLBlockCode ,
                              Occupancy ,
                              LocationCurrency ,
                              PremiumAmount ,
                              EffectiveDate ,
                              SumInsuredNetFac ,
                              PremiumNetFac ,
                              --housekeeping fields
                         	    --raw_location_movement_key ,
	                            transaction_date ,
	                            accounting_period_date ,
	                            fx_period_date ,
	                            create_reversal_flag ,
	                            is_reversal ,
	                            reversal_of ,
	                            reversal_datetime ,
	                            insert_datetime ,
	                            modify_datetime ,
	                            start_datetime ,
	                            end_datetime ,
	                            hash_value
		                    )
		                SELECT  RiskID ,
                              LocationID ,
                              ClientName ,
                              ExpiryDate ,
                              InceptionDate ,
                              TargetRisk ,
                              NoOfLocations ,
                              Description ,
                              Country ,
                              CrestaZone ,
                              ZipCode ,
                              Lat ,
                              Long ,
                              BuildingSumInsured ,
                              Contents ,
                              Stocks ,
                              Other ,
                              PDTotal ,
                              GrossProfit ,
                              AICOW ,
                              BIOther ,
                              BITotal ,
                              TotalSumInsured ,
                              IntemnityPeriod ,
                              EMLPD ,
                              EMLBI ,
                              Construction ,
                              RMSConstruction ,
                              YearBuilt ,
                              NoOfFloors ,
                              FireProtection ,
                              SpotFACPurchased ,
                              EarthquakeCoverage ,
                              FloodCoverage ,
                              WindstormCoverage ,
                              NLEPD ,
                              NLEBI ,
                              TradeGroup ,
                              AcceptanceCategory ,
                              Active ,
                              CreatedBy ,
                              CreatedDate ,
                              ModifiedBy ,
                              ModifiedDate ,
                              EMLCalculated ,
                              NLECalculated ,
                              Address ,
                              DICDIL ,
                              GeocodeAccuracy ,
                              EarthQuake ,
                              Volcano ,
                              TropicalCyclone ,
                              ExtraTropicalStorm ,
                              Tornado ,
                              HailStorm ,
                              Lightning ,
                              StormSurge ,
                              Wildfire ,
                              Tsunami ,
                              FlashFlood ,
                              RiverFlood ,
                              Popuulation ,
                              Elevation ,
                              EMLBlockCode ,
                              Occupancy ,
                              LocationCurrency ,
                              PremiumAmount ,
                              EffectiveDate ,
                              SumInsuredNetFac ,
                              PremiumNetFac ,
                              --housekeeping fields
--                         	    raw_location_movement_key ,                            
                              @transactionDate ,
                              @accountingPeriodDate ,
                              mt.K1PERIOD_OF_TIME ,  --fx_period_date
	                            0 , --create_reversal_flag ,
	                            0 , --is_reversal ,
	                            NULL , --reversal_of ,
	                            NULL , --reversal_datetime ,
	                            @v_process_start_datetime , --insert_datetime ,
	                            NULL , --modify_datetime ,
	                            @v_process_start_datetime , --start_datetime ,
	                            NULL , --end_datetime ,
                              hash_value
		                FROM ##temp_horizon_location_movements_merge_output mo
                    JOIN EDW_PREPROD.dbo.MAP_TIME mt
                    ON ISNULL(mo.EffectiveDate, @transactionDate) BETWEEN mt.K2PERIOD_OF_TIME AND DATEADD(ss, -1, mt.K2PERIOD_OF_TIME_1)           
		                WHERE MergeAction = 'UPDATE'
		                AND LocationID IS NOT NULL

                  --This updates the old record to store the effective date of the new record in
                  --the reversal_datetime field.
                  -- We want the reversal to have the effective date of the new record, but the original should
                  --preserve its own effective date.
                  UPDATE reversals
                  SET reversals.reversal_datetime = latest.EffectiveDate
                  FROM AW_SRC.horizon.horizon_location_movements reversals
                  JOIN AW_SRC.horizon.horizon_location_movements latest
                  ON reversals.LocationID = latest.LocationId
                  WHERE reversals.create_reversal_flag = 1
                  AND latest.end_datetime IS NULL
                  
              --Process reversals

              INSERT INTO horizon.horizon_location_movements
              (
                              RiskID ,
                              LocationID ,
                              ClientName ,
                              ExpiryDate ,
                              InceptionDate ,
                              TargetRisk ,
                              NoOfLocations ,
                              Description ,
                              Country ,
                              CrestaZone ,
                              ZipCode ,
                              Lat ,
                              Long ,
                              BuildingSumInsured ,
                              Contents ,
                              Stocks ,
                              Other ,
                              PDTotal ,
                              GrossProfit ,
                              AICOW ,
                              BIOther ,
                              BITotal ,
                              TotalSumInsured ,
                              IntemnityPeriod ,
                              EMLPD ,
                              EMLBI ,
                              Construction ,
                              RMSConstruction ,
                              YearBuilt ,
                              NoOfFloors ,
                              FireProtection ,
                              SpotFACPurchased ,
                              EarthquakeCoverage ,
                              FloodCoverage ,
                              WindstormCoverage ,
                              NLEPD ,
                              NLEBI ,
                              TradeGroup ,
                              AcceptanceCategory ,
                              Active ,
                              CreatedBy ,
                              CreatedDate ,
                              ModifiedBy ,
                              ModifiedDate ,
                              EMLCalculated ,
                              NLECalculated ,
                              Address ,
                              DICDIL ,
                              GeocodeAccuracy ,
                              EarthQuake ,
                              Volcano ,
                              TropicalCyclone ,
                              ExtraTropicalStorm ,
                              Tornado ,
                              HailStorm ,
                              Lightning ,
                              StormSurge ,
                              Wildfire ,
                              Tsunami ,
                              FlashFlood ,
                              RiverFlood ,
                              Popuulation ,
                              Elevation ,
                              EMLBlockCode ,
                              Occupancy ,
                              LocationCurrency ,
                              PremiumAmount ,
                              EffectiveDate ,
                              SumInsuredNetFac ,
                              PremiumNetFac ,
                              --housekeeping fields
                         	    --raw_location_movement_key ,
	                            transaction_date ,
	                            accounting_period_date ,
	                            fx_period_date ,
	                            create_reversal_flag ,
	                            is_reversal ,
	                            reversal_of ,
	                            reversal_datetime ,
	                            insert_datetime ,
	                            modify_datetime ,
	                            start_datetime ,
	                            end_datetime ,
	                            hash_value
		                    )
                       SELECT    RiskID ,
                            LocationID ,
                            ClientName ,
                            ExpiryDate ,
                            InceptionDate ,
                            TargetRisk ,
                            NoOfLocations ,
                            Description ,
                            Country ,
                            CrestaZone ,
                            ZipCode ,
                            Lat ,
                            Long ,
                            (BuildingSumInsured * -1) ,
                            (Contents * -1) ,
                            (Stocks * -1) ,
                            (Other * -1) ,
                            (PDTotal * -1) ,
                            (GrossProfit * -1) ,
                            (AICOW * -1) ,
                            (BIOther * -1) ,
                            (BITotal * -1) ,
                            (TotalSumInsured * -1) ,
                            IntemnityPeriod ,
                            EMLPD ,
                            EMLBI ,
                            Construction ,
                            RMSConstruction ,
                            YearBuilt ,
                            NoOfFloors ,
                            FireProtection ,
                            SpotFACPurchased ,
                            EarthquakeCoverage ,
                            FloodCoverage ,
                            WindstormCoverage ,
                            NLEPD ,
                            NLEBI ,
                            TradeGroup ,
                            AcceptanceCategory ,
                            Active ,
                            CreatedBy ,
                            CreatedDate ,
                            ModifiedBy ,
                            ModifiedDate ,
                            (EMLCalculated * -1) ,
                            (NLECalculated * -1) ,
                            Address ,
                            DICDIL ,
                            GeocodeAccuracy ,
                            EarthQuake ,
                            Volcano ,
                            TropicalCyclone ,
                            ExtraTropicalStorm ,
                            Tornado ,
                            HailStorm ,
                            Lightning ,
                            StormSurge ,
                            Wildfire ,
                            Tsunami ,
                            FlashFlood ,
                            RiverFlood ,
                            Popuulation ,
                            Elevation ,
                            EMLBlockCode ,
                            Occupancy ,
                            LocationCurrency ,
                            (PremiumAmount * -1),
                            reversal_datetime AS EffectiveDate ,
                            (SumInsuredNetFac * -1),
                            (PremiumNetFac * -1),
                            --housekeeping fields
--                         	    raw_location_movement_key ,
	                          transaction_date ,
	                          accounting_period_date ,
	                          fx_period_date ,
	                          0 , --create_reversal_flag ,
	                          1 , --is_reversal ,
	                          raw_location_movement_key , --reversal_of ,
	                          @v_process_start_datetime , --reversal_datetime ,
	                          insert_datetime ,
	                          @v_process_start_datetime , --modify_datetime ,
	                          start_datetime ,
	                          NULL , --end_datetime ,                              
                            SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                                              ( ISNULL(RTRIM(RiskID),'')
                                                              + ISNULL(RTRIM(LocationID),'')
                                                              + ISNULL(RTRIM(ClientName),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),ExpiryDate,112)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),InceptionDate,112)),'')
                                                              + ISNULL(RTRIM(TargetRisk),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),NoOfLocations)),'')
                                                              + ISNULL(RTRIM(Description),'')
                                                              + ISNULL(RTRIM(Country),'')
                                                              + ISNULL(RTRIM(CrestaZone),'')
                                                              + ISNULL(RTRIM(ZipCode),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(20),Lat)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(20),Long)),'')
                                                              + ISNULL(RTRIM((BuildingSumInsured * -1)),'')
                                                              + ISNULL(RTRIM((Contents * -1)),'')
                                                              + ISNULL(RTRIM((Stocks * -1)),'')
                                                              + ISNULL(RTRIM((Other * -1)),'')
                                                              + ISNULL(RTRIM((PDTotal * -1)),'')
                                                              + ISNULL(RTRIM((GrossProfit * -1)),'')
                                                              + ISNULL(RTRIM((AICOW * -1)),'')
                                                              + ISNULL(RTRIM((BIOther * -1)),'')
                                                              + ISNULL(RTRIM((BITotal * -1)),'')
                                                              + ISNULL(RTRIM((TotalSumInsured * -1)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),IntemnityPeriod)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),EMLPD)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),EMLBI)),'')
                                                              + ISNULL(RTRIM(Construction),'')
                                                              + ISNULL(RTRIM(RMSConstruction),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),YearBuilt)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),NoOfFloors)),'')
                                                              + ISNULL(RTRIM(FireProtection),'')
                                                              + ISNULL(RTRIM(SpotFACPurchased),'')
                                                              + ISNULL(RTRIM(EarthquakeCoverage),'')
                                                              + ISNULL(RTRIM(FloodCoverage),'')
                                                              + ISNULL(RTRIM(WindstormCoverage),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),NLEPD)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),NLEBI)),'')
                                                              + ISNULL(RTRIM(TradeGroup),'')
                                                              + ISNULL(RTRIM(AcceptanceCategory),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(1),Active)),'')
                                                              + ISNULL(RTRIM(CreatedBy),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),CreatedDate,112)),'')
                                                              + ISNULL(RTRIM(ModifiedBy),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),ModifiedDate,112)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(28),(EMLCalculated * -1))),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(28),(NLECalculated * -1))),'')
                                                              + ISNULL(RTRIM(Address),'')
                                                              + ISNULL(RTRIM(DICDIL),'')
                                                              + ISNULL(RTRIM(GeocodeAccuracy),'')
                                                              + ISNULL(RTRIM(EarthQuake),'')
                                                              + ISNULL(RTRIM(Volcano),'')
                                                              + ISNULL(RTRIM(TropicalCyclone),'')
                                                              + ISNULL(RTRIM(ExtraTropicalStorm),'')
                                                              + ISNULL(RTRIM(Tornado),'')
                                                              + ISNULL(RTRIM(HailStorm),'')
                                                              + ISNULL(RTRIM(Lightning),'')
                                                              + ISNULL(RTRIM(StormSurge),'')
                                                              + ISNULL(RTRIM(Wildfire),'')
                                                              + ISNULL(RTRIM(Tsunami),'')
                                                              + ISNULL(RTRIM(FlashFlood),'')
                                                              + ISNULL(RTRIM(RiverFlood),'')
                                                              + ISNULL(RTRIM(Popuulation),'')
                                                              + ISNULL(RTRIM(Elevation),'')
                                                              + ISNULL(RTRIM(EMLBlockCode),'')
                                                              + ISNULL(RTRIM(Occupancy),'')
                                                              + ISNULL(RTRIM(LocationCurrency),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(28),PremiumAmount)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(10),EffectiveDate,112)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(28),SumInsuredNetFac)),'')
                                                              + ISNULL(RTRIM(CONVERT(varchar(28),PremiumNetFac)),'')                                                              
                                         ))), 3,
                                      32) AS hash_value
                  FROM AW_SRC.horizon.horizon_location_movements
                  WHERE create_reversal_flag  = 1

                  --For any record we have made a reversal for, we will have a new record.
                  --We want to use the CreatedDate of this new record as the CreatedDate
                  --of our reversal too.
                  --We have the new records in a temp table, so get the creation date from there.
                  UPDATE reversals
                  SET reversals.CreatedDate = latest.CreatedDate
                  FROM AW_SRC.horizon.horizon_location_movements reversals
                  JOIN ##temp_horizon_location_movements_merge_output latest
                  ON reversals.LocationID = latest.LocationId
                  WHERE reversals.is_reversal = 1

                  -- Update the records that were reversed to indicate that they were dealt with
                  UPDATE AW_SRC.horizon.horizon_location_movements
                  SET create_reversal_flag = 0
                  WHERE create_reversal_flag  = 1                                    

		/*Gather info for etl_controller*/
			
            SELECT  @v_rows_processed = COUNT(*)
            FROM    AW_SRC.horizon.horizon_location_movements (NOLOCK)
            WHERE   start_datetime >= @v_process_start_datetime
                    OR end_datetime >= @v_process_start_datetime

            SET @v_last_processed_event_id = SCOPE_IDENTITY()
            SET @v_process_end_datetime = CURRENT_TIMESTAMP
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id)                                                

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id									
							

            COMMIT TRANSACTION 

        END TRY

        BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END

            SET @v_process_end_datetime = CURRENT_TIMESTAMP

            SET @v_user_message = 'Error: Loading horizon.horizon_location_movements between '
                + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
                + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id
                        
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team'
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

        END CATCH

    END
	

