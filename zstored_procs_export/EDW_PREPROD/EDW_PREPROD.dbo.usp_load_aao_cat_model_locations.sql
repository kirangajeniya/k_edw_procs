-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_aao_cat_model_locations


--EXEC dbo.usp_load_aao_cat_model_locations

CREATE PROCEDURE dbo.usp_load_aao_cat_model_locations
AS /*****************************************************************************
	**		Name:	dbo.usp_load_aao_cat_model_locations
	**		Desc:	Loads dbo.aao_cat_model_locations.
	**
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
	**		14/09/2016	Robert Mc Gonigle  Initial version.
	**                                   AccuRev #2790. INC0313383, CCB #7535.
	**		08/11/2016	Robert Mc Gonigle  Added indemnity_period_policy column.
	**                                   AccuRev #2987. INC0323418, CCB #7739.
	**		23/11/2016	Robert Mc Gonigle  Performance enhancement.
	**                                   AccuRev #3052. INC0326975, CCB #7835.
	**     27/07/2021   Punna Reddy      Convert Accumulation Load to Delta
	******************************************************************************/
  
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 
	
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
        @v_object_name VARCHAR(50); 

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN

        BEGIN TRY 

	DECLARE @days_tostage INT;
	SELECT  @days_tostage = control_value_int
	FROM    EDW_PREPROD.edw2.build_control
	WHERE   control_name = 'accumulation_days_to_load';

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.#temp_cat') )
                DROP TABLE #temp_cat;

          CREATE TABLE #temp_cat(
--          aao_cat_model_locations_id BIGINT IDENTITY (1, 1) NOT NULL,
          location_bkey NVARCHAR(150) NULL,
          policy_number nvarchar(50) NULL,
          horizon_reference_number VARCHAR(150) NULL,
	        EML_block_code NVARCHAR(150) NULL,
          location_id VARCHAR(100) NULL,
          indemnity_period VARCHAR(25) NULL,
          indemnity_period_policy VARCHAR(25) NULL,
          policy_currency nvarchar(10) NULL,
          building_sum_insured_orig money NULL,
          stock_sum_insured_orig money NULL,
          bi_other_sum_insured_orig money NULL,
          pd_total money NULL,
          contents money NULL,
          bi_total money NULL,
          policy_excess money NULL,
          policy_limit money NULL,
          property_damage_deductible money NULL,
          gross_profit money NULL, 
	        cresta_zone NVARCHAR(50) NULL,
          policy_occupation NVARCHAR(500) NULL,
          policy_status NVARCHAR(20) NULL,
          branch NVARCHAR(50) NULL,
          occupancy NVARCHAR(150) NULL,
          acceptance_category NVARCHAR(50) NULL,
	        construction NVARCHAR(50) NULL,
	        risk_location_country VARCHAR(100) NULL,
	        description NVARCHAR(500) NULL,
	        trade_group NVARCHAR(50) NULL,
	        risk_summary NVARCHAR(50) NULL,
	        trade_industry NVARCHAR(500) NULL,
	        underwriter_name NVARCHAR(100) NULL,
	        underwriters_summary NVARCHAR(500) NULL,
	        assured_address NVARCHAR(500) NULL,
	        risk_characteristics NVARCHAR(500) NULL,
	        RMS_construction NVARCHAR(50) NULL,
	        fire_protection NVARCHAR(50) NULL,
          zipcode nvarchar(50) NULL,
          country nvarchar(10) NULL,
          latitude decimal(10,6) NULL,
          longitude decimal(10,6) NULL,
          geocode_accuracy nvarchar(50) NULL,
          location_currency nvarchar(10) NULL,
	        risk_secured_date DATETIME NULL,
	        expiry_date DATETIME NULL,
	        year_built INT NULL,
	        no_of_locations INT NULL,
	        no_of_floors INT NULL,
	        spot_FAC_purchased CHAR(1) NULL,
	        DICDIL CHAR(1) NULL,
	        earthquake_coverage CHAR(1) NULL,
	        flood_coverage CHAR(1) NULL,
	        windstorm_coverage CHAR(1) NULL,
          pdbi_gross_sum_insured money NULL, 
          pdbi_net_fac_sum_insured money NULL, 
          other money NULL, 
          AICOW money NULL, 
          aw_written_line money NULL, 
          aw_signed_line money NULL, 
          aw_exposure_tsi money NULL, 
          bi_deductible_amount money NULL, 
          bi_deductible_days int NULL,
          policy_fx_rate decimal(28, 6) NULL,
	        inception_date DATETIME NULL,
	        new_renewal NVARCHAR(10) NULL,
	        class_code NVARCHAR(50) NULL,
	        subclass_code NVARCHAR(200) NULL,
	        assured_name NVARCHAR(250) NULL,             
          latest_endorsement_effective_date datetime NULL
)
CREATE NONCLUSTERED INDEX ICX_tem_cat ON #temp_cat  (location_id);
           INSERT INTO #temp_cat
           (location_bkey
           ,policy_number
           ,horizon_reference_number
           ,EML_block_code
           ,location_id
           ,indemnity_period
           ,indemnity_period_policy
           ,policy_currency
           ,building_sum_insured_orig
           ,stock_sum_insured_orig
           ,bi_other_sum_insured_orig
           ,pd_total
           ,contents
           ,bi_total
           ,policy_excess
           ,policy_limit
           ,property_damage_deductible
           ,gross_profit
           ,cresta_zone
           ,policy_occupation
           ,policy_status
           ,branch
           ,occupancy
           ,acceptance_category
           ,construction
           ,risk_location_country
           ,description
           ,trade_group
           ,risk_summary
           ,trade_industry
           ,underwriter_name
           ,underwriters_summary
           --,assured_address
           ,risk_characteristics
           ,RMS_construction
           ,fire_protection
           ,zipcode
           ,country
           ,latitude
           ,longitude
           ,geocode_accuracy
           ,location_currency
           ,risk_secured_date
           ,expiry_date
           ,year_built
           ,no_of_locations
           ,no_of_floors
           ,spot_FAC_purchased
           ,DICDIL
           ,earthquake_coverage
           ,flood_coverage
           ,windstorm_coverage
           ,pdbi_gross_sum_insured
           ,pdbi_net_fac_sum_insured
           ,other
           ,AICOW
           ,aw_written_line
           ,aw_signed_line
           ,aw_exposure_tsi
           ,bi_deductible_amount
           ,bi_deductible_days
           ,policy_fx_rate
	         ,inception_date
	         ,new_renewal
	         ,class_code
	         ,subclass_code
           ,latest_endorsement_effective_date
           )
 SELECT  CASE WHEN ISNULL(HRI.RiskID, '') = ''THEN 'genius_policy_number'
								 ELSE HRI.RiskID
								END AS location_bkey ,
								'genius_policy_number' AS policy_number,
								ISNULL(HRI.RiskID, '') AS horizon_reference_number ,
								ISNULL(REPLACE(HL.EMLBlockCode, ' ',''), '')  EML_block_code ,
								HL.LocationID ,
								ISNULL(HL.IntemnityPeriod, 0) AS indemnity_period,
								ISNULL(HD.IndeminityPeriod, 0) AS indemnity_period_policy,
								ISNULL(HD.PolicyCurrency, '') AS policy_currency ,
								HL.BuildingSumInsured AS building_sum_insured_orig ,
								HL.Stocks AS  stock_sum_insured_orig ,
								ISNULL(HL.BIOther, 0) AS  bi_other_sum_insured_orig ,
								HL.PDTotal AS pd_total ,
								HL.Contents AS contents ,
								HL.BITotal AS bi_total ,
								ISNULL(HD.PolicyAttachment, 0) AS policy_excess ,
								ISNULL(HD.PolicyLimit, 0)  AS policy_limit ,
								ISNULL(HD.PropertyDamageDeductible, 0) AS     property_damage_deductible ,
								HL.GrossProfit AS gross_profit ,
								ISNULL(HL.CrestaZone, '') AS cresta_zone ,
								CASE WHEN ( mc_po.Description = ''OR mc_po.Description IS NULL) THEN ISNULL(HBI.OccupationWorksInterest, '')
									ELSE ISNULL(mc_po.Description, '')
								END AS  policy_occupation ,
								CASE WHEN ( mc_ps.Description = ''OR mc_ps.Description IS NULL) THEN ISNULL(HBI.PolicyStatus, '')
									 ELSE ISNULL(mc_ps.Description, '')
								END AS policy_status ,
								CASE WHEN ( mc_b.Description = ''OR mc_b.Description IS NULL) THEN ISNULL(HBI.RSAProducingOffice, '')
									 ELSE ISNULL(mc_b.Description, '')
								END AS branch ,
								ISNULL(HL.Occupancy, '')  AS  occupancy ,
								HL.AcceptanceCategory AS  acceptance_category ,                            
								HL.Construction AS construction ,
								CASE WHEN ( mc_rlc.Description = ''OR mc_rlc.Description IS NULL) THEN ISNULL(HL.Country, '')
									 ELSE ISNULL(mc_rlc.Description, '')
								END AS risk_location_country ,
								ISNULL(HL.Description, '')  AS  description ,
								HL.TradeGroup    AS  trade_group ,
								CAST( ISNULL(HBI.RiskSummary, '') AS NVARCHAR(50)) AS risk_summary ,
								CASE WHEN ( mc_pti.Description = ''OR mc_pti.Description IS NULL) THEN ISNULL(HBI.TradeIndustry, '')
									 ELSE ISNULL(mc_pti.Description, '')
								END AS    trade_industry ,
								ISNULL(tu.UserName, '')   AS   underwriter_name ,
								CAST(     ISNULL(HN.UnderwritersSummary, '') AS NVARCHAR(500)) AS underwriters_summary ,
								--CAST(assured_address AS NVARCHAR(500)) AS assured_address ,
								CAST(ISNULL(HN.RiskCharacteristics, '') AS NVARCHAR(500)) AS risk_characteristics ,
								HL.RMSConstruction AS RMS_construction ,
								HL.FireProtection AS  fire_protection ,
								ISNULL(HL.ZipCode, '') AS zipcode ,
								ISNULL(HL.Country, '') AS  country ,
								HL.Lat AS  latitude ,
								HL.Long AS longitude ,
								CASE WHEN ( mc_gca.Description = ''OR mc_gca.Description IS NULL) THEN ISNULL(HL.GeocodeAccuracy, '')
									 ELSE ISNULL(mc_gca.Description, '')
								END AS geocode_accuracy ,
								HL.LocationCurrency AS   location_currency ,
								ISNULL(HP.RiskSecured, '1900-01-01 00:00:00') AS risk_secured_date ,
								ISNULL(HBI.ExpiryDate, '1900-01-01 00:00:00') AS expiry_date ,
								HL.YearBuilt AS year_built ,
								HL.NoOfLocations AS no_of_locations ,
								HL.NoOfFloors AS no_of_floors ,
								HL.SpotFACPurchased AS spot_FAC_purchased ,                            
								HL.DICDIL AS DICDIL ,
								HL.EarthquakeCoverage AS earthquake_coverage ,
								HL.FloodCoverage AS flood_coverage ,
								HL.WindstormCoverage AS windstorm_coverage ,
								HL.TotalSumInsured AS pdbi_gross_sum_insured ,
								ISNULL(HL.SumInsuredNetFac, 0) As pdbi_net_fac_sum_insured ,
								HL.Other AS other ,
								HL.AICOW AS AICOW ,
								ISNULL(HD.RSAWrittenLine, 0) AS aw_written_line ,
								ISNULL(HD.RSASignedLine, 0) AS aw_signed_line ,
								ISNULL(HD.RSAExposureTSI, 0) AS aw_exposure_tsi ,
								ISNULL(HD.BIDeductibleAmount, 0) AS bi_deductible_amount ,
								ISNULL(HD.BIDeductibleDays, 0) AS  bi_deductible_days ,
								ISNULL(HD.PolicyCurrencyExchangeRate, 0) AS policy_fx_rate ,
								ISNULL(HL.InceptionDate, '1900-01-01 00:00:00') AS inception_date ,
								'' AS new_renewal ,
								CASE WHEN ( mc_cc.Description = ''OR mc_cc.Description IS NULL) THEN ISNULL(HBI.ClassCode, '')
									 ELSE ISNULL(mc_cc.Description, '')
								END AS class_code,
								CASE WHEN ( mc_scc.Description = ''OR mc_scc.Description IS NULL) THEN ISNULL(HBI.SubClassCode, '')
									 ELSE ISNULL(mc_scc.Description, '')
								END AS subclass_code,
								ISNULL(HL.EffectiveDate, '1900-01-01 00:00:00') AS latest_endorsement_effective_date                
                                    
                              FROM      AW_STG.horizon.Horizon_RiskInformation HRI
                                        LEFT OUTER JOIN AW_STG.horizon.Horizon_BasicInformation HBI ON HBI.RiskID = HRI.RiskID
                                                              AND HBI.Active = 1
                                        LEFT OUTER JOIN AW_STG.horizon.Horizon_Details HD ON HD.RiskID = HRI.RiskID
                                                              AND HD.Active = 1
                                        INNER JOIN AW_STG.horizon.Horizon_Locations HL ON HL.RiskID = HRI.RiskID
                                                              AND HL.Active = 1
                                        LEFT OUTER JOIN AW_STG.horizon.Horizon_Notes HN ON HN.RiskID = HRI.RiskID
                                                              AND HN.Active = 1
                                        LEFT OUTER JOIN AW_STG.horizon.Horizon_Processing HP ON HP.RiskID = HRI.RiskID
                                                              AND HP.Active = 1
                                        LEFT OUTER JOIN AW_STG.horizon.Horizon_FACRI HF ON HF.RiskID = HRI.RiskID
                                                              AND HF.Active = 1
                                        --this join kills performance
                                        --LEFT OUTER JOIN AW_STG.horizon.Horizon_ProgramInformation HPI ON HPI.ProgramID = HRI.ProgramID
                                        --                      AND HPI.Active = 1
                                        LEFT JOIN aw_stg.horizon.Horizon_Master_Common mc_pti
                                        ON mc_pti.ColumnName = 'Policy Trade/Industry'
                                        AND mc_pti.Code = HBI.TradeIndustry-- COLLATE DATABASE_DEFAULT
                                        AND mc_pti.Active = 1                                        
                                        LEFT JOIN aw_stg.horizon.Horizon_Master_Common mc_ps
                                        ON mc_ps.ColumnName = 'Policy Status'
                                        AND mc_ps.Code = HBI.PolicyStatus-- COLLATE DATABASE_DEFAULT
                                        AND mc_ps.Active = 1                                                                                                                                              
                                        LEFT JOIN aw_stg.horizon.Horizon_Master_Common mc_po
                                        ON mc_po.ColumnName = 'Policy Occupation'
                                        AND mc_po.Code = HBI.OccupationWorksInterest-- COLLATE DATABASE_DEFAULT
                                        AND mc_po.Active = 1                                                                               
                                        LEFT JOIN aw_stg.horizon.Horizon_Master_Common mc_b
                                        ON mc_b.ColumnName = 'RSA Producing Office'
                                        AND mc_b.Code = HBI.RSAProducingOffice-- COLLATE DATABASE_DEFAULT                                        
                                        AND mc_b.Active = 1                                        
                                        LEFT JOIN aw_stg.horizon.Horizon_Master_Common mc_rlc
                                        ON mc_rlc.ColumnName = 'Country'
                                        AND mc_rlc.Code = HL.Country-- COLLATE DATABASE_DEFAULT  
                                        AND mc_rlc.Active = 1
                                        LEFT JOIN aw_stg.horizon.Horizon_Master_Common mc_gca
                                        ON mc_gca.ColumnName = 'GeoCodeAccuracy'
                                        AND mc_gca.Code = HL.GeocodeAccuracy
                                        AND mc_gca.Active = 1
                                        LEFT JOIN aw_stg.horizon.Horizon_Master_Common mc_cc
                                        ON mc_cc.ColumnName = 'Class Code'
                                        AND mc_cc.Code = HBI.ClassCode
                                        AND mc_cc.Active = 1
                                        LEFT JOIN aw_stg.horizon.Horizon_Master_Common mc_scc
                                        ON mc_scc.ColumnName = 'SubClass Code'
                                        AND mc_scc.Code = HBI.SubClassCode
                                        AND mc_scc.Active = 1
                                        LEFT JOIN aw_stg.horizon.tUser tu
                                        ON tu.UserID = HBI.Underwriter
                                        
                              WHERE     HL.Active = 1
                                        AND HL.CreatedDate > '2016-03-31'
										AND HL.ModifiedDate >= GETDATE() -@days_tostage
                                        AND ( ISNULL(HL.BuildingSumInsured, 0)
                                              + ISNULL(HL.Other, 0)
                                              + ISNULL(HL.Stocks, 0)
                                              + ISNULL(HL.Contents, 0)
                                              + ISNULL(HL.AICOW, 0)
                                              + ISNULL(HL.BIOther, 0)
                                              + ISNULL(HL.GrossProfit, 0) != 0 )
                                              --AND HBI.RiskID = 'C008479P16AE001'
                           ;

            UPDATE cat
            SET new_renewal = CASE ISNULL(HPI.NewRenewal, '') WHEN 'N' THEN 'New' WHEN 'R' THEN 'Renewal' ELSE '' END
            FROM #temp_cat cat
            LEFT JOIN AW_STG.horizon.Horizon_ProgramInformation HPI
            --ProgramID is just RiskID minus the last 3 chars
            ON HPI.ProgramID = SUBSTRING(cat.horizon_reference_number, 1, (LEN(cat.horizon_reference_number) - 3))            
            AND HPI.Active = 1

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.#customer_addresses') )
                DROP TABLE #customer_addresses;
    
            CREATE TABLE #customer_addresses
                (
                  RiskID NVARCHAR(150) NULL,
                  CustomerID VARCHAR(7) NULL ,
                  assured_name NVARCHAR(250) NULL ,
                  assured_address NVARCHAR(500) NULL
                );
                
            INSERT INTO #customer_addresses (RiskID, CustomerID)
            SELECT DISTINCT horizon_reference_number, CustomerID = SUBSTRING(HRI.horizon_reference_number, 1, 7)
            FROM #temp_cat HRI

            UPDATE cat
            SET assured_address = REPLACE((CASE WHEN (ISNULL(HCI.StreetAddress1, '') + ', '
                                                     + ISNULL(HCI.StreetAddress2, '') + ', ' + ISNULL(HCI.CityName, '') + ', '
                                                     + ISNULL(CAST(HCI.ZipCode AS nvarchar), '') + ', '
                                                     + ISNULL(HCI.Country, '')) = ', , , , ' THEN '' ELSE
                                                     (ISNULL(HCI.StreetAddress1, '') + ', '
                                                     + ISNULL(HCI.StreetAddress2, '') + ', ' + ISNULL(HCI.CityName, '') + ', '
                                                     + ISNULL(CAST(HCI.ZipCode AS nvarchar), '') + ', '
                                                     + ISNULL(HCI.Country, '')) END), ', , ', '')
              , assured_name = ISNULL(HCI.InsuredName, '')
            FROM #customer_addresses cat
            LEFT JOIN aw_stg.horizon.Horizon_CustomerInformation HCI
            ON cat.CustomerID = HCI.CustomerID


            UPDATE HRI
            SET hri.assured_address = cat.assured_address
            , hri.assured_name = cat.assured_name
            FROM #temp_cat HRI
            LEFT JOIN #customer_addresses cat
            ON HRI.horizon_reference_number = cat.RiskID
		
            BEGIN TRANSACTION; 

    ----------------------------------------
    -- START HORIZON SECTION
    ----------------------------------------
	        ---Delete and Reinsert current load data
	         DELETE aom 
			 FROM EDW_PREPROD.dbo.aao_cat_model_locations aom
			 INNER JOIN #temp_cat AS tc ON aom.location_id = tc.location_id COLLATE DATABASE_DEFAULT
										 AND aom.horizon_reference_number = tc.horizon_reference_number COLLATE DATABASE_DEFAULT
			 ;
			---Delete Orphan locations
			DELETE aom FROM EDW_PREPROD.dbo.aao_cat_model_locations aom
			LEFT JOIN AW_STG.horizon.Horizon_Locations AS hl ON aom.[location_id] = hl.LocationID 
												 AND aom.horizon_reference_number = hl.RiskID COLLATE DATABASE_DEFAULT

			WHERE hl.LocationID IS NULL;
			---Delete inactive Loations
			DELETE aom FROM EDW_PREPROD.dbo.aao_cat_model_locations aom
			INNER JOIN AW_STG.horizon.Horizon_Locations AS hl ON aom.[location_id] = hl.LocationID 
												 AND aom.horizon_reference_number = hl.RiskID COLLATE DATABASE_DEFAULT

			WHERE hl.Active = 0
			AND HL.CreatedDate > '2016-03-31';


           INSERT INTO EDW_PREPROD.dbo.aao_cat_model_locations
           (location_bkey
           ,policy_number
           ,horizon_reference_number
           ,EML_block_code
           ,location_id
           ,indemnity_period
           ,indemnity_period_policy
           ,policy_currency
           ,building_sum_insured_orig
           ,stock_sum_insured_orig
           ,bi_other_sum_insured_orig
           ,pd_total
           ,contents
           ,bi_total
           ,policy_excess
           ,policy_limit
           ,property_damage_deductible
           ,gross_profit
           ,cresta_zone
           ,policy_occupation
           ,policy_status
           ,branch
           ,occupancy
           ,acceptance_category
           ,construction
           ,risk_location_country
           ,description
           ,trade_group
           ,risk_summary
           ,trade_industry
           ,underwriter_name
           ,underwriters_summary
           ,assured_address
           ,risk_characteristics
           ,RMS_construction
           ,fire_protection
           ,zipcode
           ,country
           ,latitude
           ,longitude
           ,geocode_accuracy
           ,location_currency
           ,risk_secured_date
           ,expiry_date
           ,year_built
           ,no_of_locations
           ,no_of_floors
           ,spot_FAC_purchased
           ,DICDIL
           ,earthquake_coverage
           ,flood_coverage
           ,windstorm_coverage
           ,pdbi_gross_sum_insured
           ,pdbi_net_fac_sum_insured
           ,other
           ,AICOW
           ,aw_written_line
           ,aw_signed_line
           ,aw_exposure_tsi
           ,bi_deductible_amount
           ,bi_deductible_days
           ,latest_endorsement_effective_date
           ,policy_fx_rate
           ,inception_date
	         ,new_renewal
	         ,class_code
	         ,subclass_code
	         ,assured_name
           )
SELECT 
location_bkey
           ,policy_number
           ,horizon_reference_number
           ,EML_block_code
           ,location_id
           ,indemnity_period
           ,indemnity_period_policy
           ,policy_currency
           ,building_sum_insured_orig
           ,stock_sum_insured_orig
           ,bi_other_sum_insured_orig
           ,pd_total
           ,contents
           ,bi_total
           ,policy_excess
           ,policy_limit
           ,property_damage_deductible
           ,gross_profit
           ,cresta_zone
           ,policy_occupation
           ,policy_status
           ,branch
           ,occupancy
           ,acceptance_category
           ,construction
           ,risk_location_country
           ,description
           ,trade_group
           ,risk_summary
           ,trade_industry
           ,underwriter_name
           ,underwriters_summary
           ,assured_address
           ,risk_characteristics
           ,RMS_construction
           ,fire_protection
           ,zipcode
           ,country
           ,latitude
           ,longitude
           ,geocode_accuracy
           ,location_currency
           ,risk_secured_date
           ,expiry_date
           ,year_built
           ,no_of_locations
           ,no_of_floors
           ,spot_FAC_purchased
           ,DICDIL
           ,earthquake_coverage
           ,flood_coverage
           ,windstorm_coverage
           ,pdbi_gross_sum_insured
           ,pdbi_net_fac_sum_insured
           ,other
           ,AICOW
           ,aw_written_line
           ,aw_signed_line
           ,aw_exposure_tsi
           ,bi_deductible_amount
           ,bi_deductible_days
           ,latest_endorsement_effective_date
           ,policy_fx_rate
           ,inception_date
	         ,new_renewal
	         ,class_code
	         ,subclass_code
	         ,assured_name
           FROM #temp_cat

    ----------------------------------------
    -- END HORIZON SECTION
    ----------------------------------------

		/*Gather info for etl_controller*/
			
            SELECT  @v_rows_processed = ROWCOUNT_BIG();

            SET @v_last_processed_event_id = SCOPE_IDENTITY();
            SET @v_process_end_datetime = CURRENT_TIMESTAMP;
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id);                                                

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id;									
							

            COMMIT TRANSACTION; 

        END TRY

        BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message = 'Error: Loading dbo.aao_cat_model_locations between '
                + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
                + CAST(@v_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id;
                        
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team';
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state );

        END CATCH;

    END;
	