-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Load_ThinFile_Coveragetrx


CREATE procedure VAULT.usp_Load_ThinFile_Coveragetrx @FileID BigINT
as
/*Exec VAULT.usp_Load_ThinFile_Coveragetrx @FileID=100000*/

BEGIN 
/*Load Coveragetrx*/

INSERT INTO [Vault].[Coveragetrx]
           ([CoverageCurrentTermAmount]
           ,[Chargetype]
           ,[CoverageName]
           ,[CoverageID]
           ,[LocationCoverageID]
           ,[LocationCoverageID_New]
           ,[GenericTransactionID]
           ,[AddressLine1]
           ,[City]
           ,[County]
           ,[ZIPCode]
           ,[StateProvince]
           ,[Country]
           ,[TransactionID]
           ,[FileId]
           ,[FileName]
           ,[Inserted_Date]
           ,[EDW_BatchID]
           ,[Row_Status]
           ,[Error_Message]
           ,[GenericInstanceNumber]
           ,[ConstructionType]
           ,[ProtectionClass]
           ,[YearBuilt]
           ,[LuxPropertyid])

select [CoverageCurrentTermAmount]
           ,[Chargetype]
           ,[CoverageName]
           ,[CoverageID]
           ,[LocationCoverageID]
           ,[LocationCoverageID_New]
           ,[GenericTransactionID]
           ,[AddressLine1]
           ,[City]
           ,[County]
           ,[ZIPCode]
           ,[StateProvince]
           ,[Country]
           ,[TransactionID]
           ,[FileId]
           ,[FileName]
           ,[Inserted_Date]
           ,[EDW_BatchID]
           ,'Processed' as [Row_Status]
           ,[Error_Message]
          , CASE  WHEN LuxPropertyid IS NULL
		      THEN 
			  CAST( DENSE_RANK() OVER( PARTITION BY TransactionID ORDER BY AddressLine1,TransactionID) AS  VARCHAR(10)) 
			  ELSE 
	    		CAST( DENSE_RANK() OVER( PARTITION BY TransactionID ORDER BY AddressLine1,TransactionID) AS  VARCHAR(10)) +'_' +
				CAST( DENSE_RANK() OVER( PARTITION BY AddressLine1,TransactionID  ORDER BY LuxPropertyid,AddressLine1,TransactionID) AS  VARCHAR(10)) 
			END	as GenericInstanceNumber
           ,[ConstructionType]
           ,[ProtectionClass]
           ,[YearBuilt]
           ,[LuxPropertyid]
from
(

SELECT 
   t.CoverageAmount as [CoverageCurrentTermAmount]
   ,loc.ChargeType as chargetype 
, Coveragetype  as [CoverageName]
,cast(cast(loc.CovID as int)as varchar(250)) as [CoverageID]
,NULL as [LocationCoverageID]
,NULL as [LocationCoverageID_New]
,T.TransactionId as [GenericTransactionID]
,CASE 
	WHEN (CHARINDEX(',',Ts.RiskAddress)-1 <= 0) THEN Ts.RiskAddress
	ELSE
	LEFT(Ts.RiskAddress, CHARINDEX(',',Ts.RiskAddress)-1)
 END AS AddressLine1
,Ts.city as City
,Ts.county County
,Ts.zip as ZipCode
,sl.Description as StateProvince	
,'USA' as Country
,T.TransactionId as [TransactionID]
,T.FileId as FileId
,T.FileName as FileName
,getdate() as [Inserted_Date]
,NULL as [EDW_BatchID]
,ts.[Error_Message]
,ts.ConstructionType as ConstructionType	
,NULL as ProtectionClass	
,ts.YEARBUILT as YearBuilt
,NULL as LuxPropertyid
	FROM Vault.ThinFileStag Ts   
	join Vault.ThinFileStag_coverages T  on ts.transactionId=t.transactionid
  left join Vault.LocCovLookup loc on loc.CovName=t.Coveragetype and case when ts.product='Homeowners' then 'VaultTF_HomeComplete' when ts.product='Excess Liability' then 'VaultTF_ExcessLiability' end = loc.product  
 left join [DM_DataStandard].[VAULT].[StateLookup] sl on ltrim(rtrim(ts.RiskState))= ltrim(rtrim(sl.state))
  where ts.FileId=@FileID
  ) a

END


