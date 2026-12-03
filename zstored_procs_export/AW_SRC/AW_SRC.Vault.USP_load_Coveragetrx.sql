-- Database: AW_SRC
-- Schema: Vault
-- Procedure: USP_load_Coveragetrx


CREATE  PROC [Vault].[USP_load_Coveragetrx] @FileId BIGINT
AS


	SET NOCOUNT ON
	SET XACT_ABORT ON

	DECLARE @v_process_name VARCHAR(100) , -- sproc/process doing the work
	@v_source_name VARCHAR(75) , -- source of data
	@v_last_processed_audit_key BIGINT ,
	@v_max_audit_key BIGINT ,
	@v_max_external_event_id BIGINT,
	@v_checkpoint BIGINT ,
	@v_process_start_datetime DATETIME , -- run start time
	@v_process_end_datetime DATETIME , -- run end time
	@v_rows_processed BIGINT , -- rows inserted
	@v_data_datetime DATETIME , -- data processed up to
	@v_user_message VARCHAR(8000) ,
	@v_error INT ,
	@v_error_severity INT ,
	
	@v_error_state INT, 
	@qry varchar(MAX), 
	@v_from VARCHAR(21), 
	@v_to VARCHAR(21) 

	SET @v_error = 0
	SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'        + OBJECT_NAME(@@PROCID)

	SET @v_rows_processed = 0
	SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT  @v_data_datetime = data_datetime,
	   @v_from = CONVERT(VARCHAR(19), data_datetime, 120),
	   @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)
	FROM    etl.dbo.etl_controller
	WHERE   process_name = @v_process_name

BEGIN TRY
	BEGIN TRANSACTION 
IF OBJECT_ID('tempdb..#Coverage') IS NOT NULL
BEGIN
    DROP TABLE #Coverage;
END;
---------------------------------------VAULT TRANSACTION-------------------------------------------------
SELECT *
INTO #Coverage
FROM
(
    SELECT CAST(X.n.value('(CoverageCurrentTermAmount)[1]', 'varchar(250)') AS DECIMAL(18, 5))*C.Multiplier CoverageCurrentTermAmount,
           C.[ChargeType],
           X.n.value('(CoverageName)[1]', 'varchar(250)') CoverageName,
           X.n.value('(CoverageID)[1]', 'varchar(250)') CoverageID,
           X.n.value('(../PolicyPhoLocationCoverageID)[1]', 'varchar(250)') LocationCoverageID,
           X.n.value('(../PolicyPHOLocationUTemplateID)[1]', 'varchar(250)') LocationCoverageID_New,
		    NULL AS LuxPropertyid,
           X.n.value('(../ReferenceCoversVaultVaultAddressLine1)[1]', 'varchar(250)') AddressLine1,
           X.n.value('(../ReferenceCoversVaultVaultAddressCity)[1]', 'varchar(250)') City,
           X.n.value('(../ReferenceCoversAddressCounty)[1]', 'varchar(250)') County,
           X.n.value('(../ReferenceCoversVaultVaultAddressZIPCode)[1]', 'varchar(250)') ZIPCode,
           X.n.value('(../ReferenceCoversVaultAddressStateProvince)[1]', 'varchar(250)') StateProvince,
           X.n.value('(../ReferenceCoversVaultAddressCountry)[1]', 'varchar(250)') Country,
		   		   null ConstructionType,
			   NULL  ProtectionClass,
				NULL  YearBuilt,
           X.n.value('(../../../../../../TransactionID)[1]', 'varchar(250)') AS TransactionID
    FROM ##Vault_Message t
        CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet/CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyPersonal/CDXFPolicyPHO/PolicyPHOJurisdiction/PolicyPHOLocationCoverage/PolicyPHOLocationCoverageObjectCoverageInformation') AS X(n)
        INNER JOIN VAULT.LocCovLookup C
            ON X.n.value('(CoverageID)[1]', 'varchar(250)') = C.[CovID]
    WHERE t.Type = 'Vault EDW PolicyTrx''s - Cron'
        AND t.PickupDate IS NULL
          AND t.FileId = @FileId
          AND C.Object = 'PolicyPHOLocationCoverage'
    UNION all
    SELECT CAST(X.n.value('(CoverageCurrentTermAmount)[1]', 'varchar(250)') AS DECIMAL(18, 5))*C.Multiplier  CoverageCurrentTermAmount,
           C.[ChargeType],
           X.n.value('(CoverageName)[1]', 'varchar(250)') CoverageName,
           X.n.value('(CoverageID)[1]', 'varchar(250)'),
           X.n.value('(../../PolicyPhoLocationCoverageID)[1]', 'varchar(250)') LocationCoverageID,
           X.n.value('(../../PolicyPHOLocationUTemplateID)[1]', 'varchar(250)') LocationCoverageID_New,
		    NULL AS LuxPropertyid,
          NULL AddressLine1,
          NULL City,
          NULL  County, 
           NULL ZIPCode,
           NULL StateProvince,
           NULL Country,
		     X.n.value('(../ReferenceCoveredAssetVaultConstructionType/text)[1]', 'varchar(250)') ConstructionType,
			    X.n.value('(../VaultProtectionClassOverride/text)[1]', 'varchar(250)') ProtectionClass,
				  X.n.value('(../ReferenceCoveredBuildingVaultYearBuiltOriginalValue)[1]', 'varchar(250)') YearBuilt,
           X.n.value('(../../../../../../../TransactionID)[1]', 'varchar(250)') AS TransactionID
    FROM ##Vault_Message t
        CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet/CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyPersonal/CDXFPolicyPHO/PolicyPHOJurisdiction/PolicyPHOLocationCoverage/PolicyPHOBuildingCoverage/PolicyPHOBuildingCoverageObjectCoverageInformation') AS X(n)
        INNER JOIN VAULT.LocCovLookup C
            ON X.n.value('(CoverageID)[1]', 'varchar(250)') = C.[CovID]
    WHERE t.Type = 'Vault EDW PolicyTrx''s - Cron'
         AND t.PickupDate IS NULL
          AND t.FileId = @FileId
          AND C.Object = 'PolicyPHOBuildingCoverage'
    UNION all
    SELECT CAST(X.n.value('(CoverageCurrentTermAmount)[1]', 'varchar(250)') AS DECIMAL(18, 5))*C.Multiplier  CoverageCurrentTermAmount,
           C.[ChargeType],
           X.n.value('(CoverageName)[1]', 'varchar(250)') CoverageName,
           X.n.value('(CoverageID)[1]', 'varchar(250)') CoverageID,
           X.n.value('(../ReferenceHomePackageRateLocatedRef)[1]', 'varchar(250)') LocationCoverageID,
           X.n.value('(../PolicyPHOLocationUTemplateID)[1]', 'varchar(250)') LocationCoverageID_New,
		    X.n.value('(../PAJScheduledPropertyUTemplate)[1]', 'varchar(250)') LuxPropertyid,
         NULL AddressLine1,
          NULL City,
          NULL  County, 
           NULL ZIPCode,
           NULL StateProvince,
           NULL Country,
		   
		   null ConstructionType,
			   NULL  ProtectionClass,
				NULL  YearBuilt,
           X.n.value('(../../../../../TransactionID)[1]', 'varchar(250)') AS TransactionID
    FROM ##Vault_Message t
        CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet/CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyPersonal/CDXFPolicyPAJ/PolicyPAJScheduledProperty/PolicyPAJScheduledPropertyObjectCoverageInformation') AS X(n)
        INNER JOIN VAULT.LocCovLookup C
            ON X.n.value('(CoverageID)[1]', 'varchar(250)') = C.[CovID]
               AND C.Object = 'PolicyPAJScheduledProperty'
    WHERE t.Type = 'Vault EDW PolicyTrx''s - Cron'
          AND t.FileId = @FileId
      AND PickupDate IS NULL
) c;


DELETE FROM #Coverage
WHERE CoverageCurrentTermAmount = 0.00000;
UPDATE  #Coverage SET StateProvince =   REPLACE
        (REPLACE
        (REPLACE
        (REPLACE
        (REPLACE
        (REPLACE
        (REPLACE
        (REPLACE
        (REPLACE
        (REPLACE (StateProvince, '0', ''),
        '1', ''),
        '2', ''),
        '3', ''),
        '4', ''),
        '5', ''),
        '6', ''),
        '7', ''),
        '8', ''),
        '9', '')
 
UPDATE  #Coverage SET Country =   REPLACE
        (REPLACE
        (REPLACE
        (REPLACE
        (REPLACE
        (REPLACE
        (REPLACE
        (REPLACE
        (REPLACE
        (REPLACE (Country, '0', ''),
        '1', ''),
        '2', ''),
        '3', ''),
        '4', ''),
        '5', ''),
        '6', ''),
        '7', ''),
        '8', ''),
        '9', '')

UPDATE C
SET LocationCoverageID_New = N.LocationCoverageID_New,
    AddressLine1 = N.AddressLine1,
	City =N.City,
	StateProvince =N.StateProvince,
	County =N.County,
	ZIPCode = N.ZIPCode,
	C.Country =N.Country

FROM #Coverage C
    INNER JOIN
    (
        SELECT LocationCoverageID,
               LocationCoverageID_New,
			   AddressLine1,
			   City,
			   StateProvince,
			   ZIPCode,
			   County,
			   Country
			   
        FROM #Coverage
        WHERE LocationCoverageID IS NOT NULL
    ) N
        ON SUBSTRING(C.LocationCoverageID, CHARINDEX('_', C.LocationCoverageID, 0) + 1, LEN(C.LocationCoverageID)) = N.LocationCoverageID
           AND C.LocationCoverageID_New IS NULL;

		   
		   
UPDATE C
SET LocationCoverageID_New = N.LocationCoverageID_New,
    AddressLine1 = N.AddressLine1,
	City =N.City,
	StateProvince =N.StateProvince,
	County =N.County,
	ZIPCode = N.ZIPCode,
	C.Country =N.Country

FROM #Coverage C
    INNER JOIN
    (
        SELECT LocationCoverageID,
               LocationCoverageID_New,
			   
			   AddressLine1,
			   City,
			   StateProvince,
			   ZIPCode,
			   County,
			   Country
			   
        FROM #Coverage
        WHERE AddressLine1 IS NOT NULL
    ) N
        ON c.LocationCoverageID = N.LocationCoverageID
           AND C.AddressLine1 IS NULL;


UPDATE C
SET LocationCoverageID_New = N.LocationCoverageID_New,
    AddressLine1 = N.AddressLine1,
	City =N.City,
	StateProvince =N.StateProvince,
	County =N.County,
	ZIPCode = N.ZIPCode,
	C.Country =N.Country

FROM #Coverage C
    INNER JOIN
    (
        SELECT LocationCoverageID,
               LocationCoverageID_New,
			   
			   AddressLine1,
			   City,
			   StateProvince,
			   ZIPCode,
			   County,
			   Country
			   
        FROM #Coverage
        WHERE AddressLine1 IS NOT NULL
    ) N
        
        ON SUBSTRING(C.LocationCoverageID, CHARINDEX('_', C.LocationCoverageID, 0) + 1, LEN(C.LocationCoverageID)) = N.LocationCoverageID
		 AND C.AddressLine1 IS NULL;


IF OBJECT_ID('tempdb..#PPUCoverage') IS NOT NULL
BEGIN
    DROP TABLE #PPUCoverage;
END;
SELECT *
INTO #PPUCoverage
FROM
(
    SELECT CAST(X.n.value('(CoverageCurrentTermAmount)[1]', 'varchar(250)') AS DECIMAL(18, 5)) CoverageCurrentTermAmount,
           X.n.value('(../ReferencePolicyPPULocationRef)[1]', 'varchar(250)') LocationCoverageID_New,
		   NULL LocationCoverageID,
		      NULL AS LuxPropertyid,
           C.[ChargeType],
           X.n.value('(CoverageName)[1]', 'varchar(250)') CoverageName,
           X.n.value('(CoverageID)[1]', 'varchar(250)') CoverageID,
           --X.n.value('(../../../../../GenericTransactionID)[1]', 'varchar(250)') GenericTransactionID,
           X.n.value('(../../../../TransactionID)[1]', 'varchar(250)') AS TransactionID
    FROM ##Vault_Message t
        CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet/CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyPersonal/PolicyPPU/PolicyPPUObjectCoverageInformation') AS X(n)
        INNER JOIN VAULT.LocCovLookup C
            ON X.n.value('(CoverageID)[1]', 'varchar(250)') = C.CovID
               AND C.Object = 'PolicyPPU'
    WHERE t.Type = 'Vault EDW PolicyTrx''s - Cron'
         AND t.PickupDate IS NULL
          AND t.FileId = @FileId
          
) x;


DELETE FROM #PPUCoverage
WHERE CoverageCurrentTermAmount = 0.00000;


IF OBJECT_ID('tempdb..#PPULocation') IS NOT NULL
BEGIN
    DROP TABLE #PPULocation;
END;
SELECT *
INTO #PPULocation
FROM
(
    SELECT X.n.value('(@osid)[1]', 'varchar(250)') LocationCoverageID,
           X.n.value('(../../ReferencePolicyPPULocationRef)[1]', 'varchar(250)') AS LocationCoverageID_new,
        --   X.n.value('(../../../../../../GenericTransactionID)[1]', 'varchar(250)') GenericTransactionID,
		   NULL AS LuxPropertyid,
           X.n.value('(ReferenceCoveredLocationVaultVaultAddressLine1)[1]', 'varchar(250)') AddressLine1,
           X.n.value('(ReferenceCoveredLocationVaultVaultAddressCity)[1]', 'varchar(250)') City,
           X.n.value('(ReferenceCoveredAddressCounty)[1]', 'varchar(250)') County,
           X.n.value('(ReferenceCoveredLocationVaultVaultAddressZIPCode)[1]', 'varchar(250)') ZIPCode,
           X.n.value('(ReferenceCoveredLocationVaultAddressStateProvince/text)[1]', 'varchar(250)') StateProvince,
           X.n.value('(ReferenceCoveredLocationVaultAddressCountry/text)[1]', 'varchar(250)') Country,
           X.n.value('(../../../../../TransactionID)[1]', 'varchar(250)') AS TransactionID
    FROM ##Vault_Message t
        CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet/CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyPersonal/PolicyPPU/PolicyPPUJurisdiction/PolicyPPUCoveredLocation') AS X(n)
    WHERE t.Type = 'Vault EDW PolicyTrx''s - Cron'
      AND t.PickupDate IS NULL
          AND t.FileId = @FileId
        
) L;

INSERT INTO #Coverage
SELECT C.CoverageCurrentTermAmount,		
		c.ChargeType,
       C.CoverageName,
       c.CoverageID,	
	   NULL AS LocationCoverageID,
      SUBSTRING(C.LocationCoverageID_New, CHARINDEX('_', C.LocationCoverageID_New, 0) + 1, LEN(C.LocationCoverageID_New)) AS    LocationCoverageID_New, 
	   C.LuxPropertyid, 
       L.AddressLine1,
       L.City,
       L.County,
       L.ZIPCode,
       L.StateProvince,
       L.Country,
	    
	   
	   NULL,
	   NULL,NULL,
	   C.TransactionID
FROM #PPUCoverage C
    INNER JOIN #PPULocation L
        ON C.LocationCoverageID_New = L.LocationCoverageID_New AND 
		c.TransactionID =L.TransactionID
WHERE L.LocationCoverageID_New = L.LocationCoverageID 


 

INSERT INTO  VAULT.Coveragetrx
( 
    FileId ,
    CoverageCurrentTermAmount,
    Chargetype,
    CoverageName,
    CoverageID,
    LocationCoverageID,
    LocationCoverageID_New,
	GenericInstanceNumber,	
    GenericTransactionID,
    AddressLine1,
    City,
    County,
    ZIPCode,
    StateProvince,
    Country,
    TransactionID,
	Inserted_Date,
	ConstructionType,
	ProtectionClass,
	YearBuilt,
	LuxPropertyid,
	Row_Status
)

SELECT  


@FileId,
CoverageCurrentTermAmount,
        ChargeType,
        CoverageName,
        CoverageID,
        LocationCoverageID,
        LocationCoverageID_New,
			CASE  WHEN LuxPropertyid IS NULL THEN 

		CAST( DENSE_RANK() OVER( PARTITION BY TransactionID ORDER BY LocationCoverageID_New,TransactionID) AS  VARCHAR(10)) 
		ELSE 
		
		CAST( DENSE_RANK() OVER( PARTITION BY TransactionID ORDER BY LocationCoverageID_New,TransactionID) AS  VARCHAR(10)) +'_' +
		CAST( DENSE_RANK() OVER( PARTITION BY LocationCoverageID_New,TransactionID  ORDER BY LuxPropertyid,LocationCoverageID_New,TransactionID) AS  VARCHAR(10)) END
		AS  GenericInstanceNumber,
		TransactionID ,
        AddressLine1,
        City,
        County,
        ZIPCode,
        StateProvince,
        Country,
        TransactionID ,
		Getdate(),
		ConstructionType,
	ProtectionClass,
	YearBuilt,
	LuxPropertyid,
	'Processed'

		FROM #Coverage;







--;WITH CTE AS (
--		select fileId,GenericTransactionid,Error_Message,Row_Status from vault.account where row_status='Failed'  AND FileId = @FileId
--		UNION
--		select fileId,GenericTransactionid,Error_Message,Row_Status from vault.Submission where row_status='Failed' AND FileId = @FileId
--		UNION
--		select fileId,GenericTransactionid,Error_Message,Row_Status from vault.transactions where row_status='Failed' AND FileId = @FileId
--		UNION
--		select fileId,GenericTransactionid,Error_Message,Row_Status from vault.Producer where row_status='Failed' AND FileId = @FileId
--		UNION
--		select fileId,GenericTransactionid,Error_Message,Row_Status from vault.Producer_Contact where row_status='Failed' AND FileId = @FileId
--		)

--		 UPDATE B
--		 SET B.Error_Message=A.Error_Message
--			,B.Row_Status=A.Row_Status
--		  FROM CTE A
--		 INNER JOIN VAULT.Coveragetrx B
--		 ON A.GenericTransactionid=B.Transactionid
--		 WHERE B.Fileid=A.FileId 

UPDATE trx  SET   trx.StateProvince= Gtrx.StateProvince FROM Vault.Coveragetrx  trx INNER JOIN 
(SELECT TransactionID ,FileId ,LocationCoverageID,LocationCoverageID_New,StateProvince FROM Vault.Coveragetrx   WHERE     StateProvince IS NOT NULL
GROUP BY TransactionID ,FileId ,LocationCoverageID,LocationCoverageID_New,StateProvince 
 )
Gtrx  ON Gtrx.FileId = trx.FileId AND Gtrx.TransactionID = trx.TransactionID AND Gtrx.LocationCoverageID_New =trx.LocationCoverageID_New
WHERE 
  trx.StateProvince  IS  NULL AND trx.FileId  =@FileId
  
  
      

	SET @v_rows_processed = ROWCOUNT_BIG()
	SET @v_last_processed_audit_key = SCOPE_IDENTITY()
	SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)

	SET @v_process_end_datetime = CURRENT_TIMESTAMP

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pn_max_external_event_id = @v_max_external_event_id,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = NULL,
	@pn_max_processed_event_id = @v_max_audit_key, 
	@ps_parameter=''

		COMMIT TRANSACTION
	END TRY
	BEGIN CATCH
		IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION ;

		SET @v_process_end_datetime = CURRENT_TIMESTAMP
		SET @v_error = ERROR_NUMBER()
		SET @v_error_severity = ERROR_SEVERITY() ;
		SET @v_error_state = ERROR_STATE() ;

	SET @v_user_message = 'Error: Loading '  + @v_process_name
		+ ' data between event range '
		+ ISNULL(CAST(@v_from AS VARCHAR), 'NULL') + ' and '
		+ ISNULL(CAST(@v_to AS VARCHAR), 'NULL') + ' .'

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = @v_user_message,
		@pn_max_processed_event_id = @v_max_audit_key,
	@ps_parameter=''
		EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

	END CATCH