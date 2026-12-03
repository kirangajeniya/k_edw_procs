-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Load_ThinFile_AdditionalFields


CREATE procedure VAULT.usp_Load_ThinFile_AdditionalFields @FileID BigINT
as
/*Exec VAULT.usp_Load_ThinFile_AdditionalFields @FileID=100000*/
BEGIN
/*Load AdditionalFields*/
INSERT INTO [Vault].[AdditionalFields]
           ([FileId]
           ,[FileName]
		   ,[TransactionId]
           ,[HouseType]
           ,[StateCode]
           ,[Dwelling]
           ,[OtherPermanentstruc]
           ,[Contents]
           ,[LossOfUse]
           ,[PersonalLiability]
           ,[Medical]
           ,[SumpPumpSewersDrains]
           ,[ResidenceType]
           ,[Tiv]
           ,[Hurricane/WindDeductible]
           ,[AopDeductible]
           ,[HomeSystemsLimit]
           ,[CyberLimit]
           ,[LiabExtension]
           ,[HspIncl]
           ,[CoverageCode]
		   ,[TerritoryCode]
		   ,[RoofShape]
		   ,OpeningProtection
		   ,SublineCode
		   ,ServiceLine
		   ,[Occupancy]
			,ExcessLiabilityCoverage
			,UninsuredUnderinsuredMotoristLiability
			,[UninsuredUnderinsuredLiability] 
			,[DirectorsAndOfficersLiability]
			,[EmploymentPracticesLiability]
			,[GenericInstanceNumber]
			,[ConstructionFlag]
			,[SLATransaction]  
			,PolicyTerm
		   ,[Inserted_Date]
           ,[Row_Status]
           ,[Error_Message]
           ,[Proccessed_Flag])

select
[FileId]
,[FileName]
,[TransactionId]
,[HouseType]
,[StateCode]
,[Dwelling]
,OtherPermanentstruc
,[Contents]
,[LossOfUse]
,[PersonalLiability]
,[Medical]
,[SumpPumpSewersDrains]
,[ResidenceType]
,[Tiv]
,[HurricaneDeductible]
,[AopDeductible]
,[HomeSystemsLimit]
,[CyberLimit]
,[LiabExtension]
,[HspIncl]
,[CoverageCode]
,[TerritoryCode]
,[RoofShape]
,OpeningProtection
,SublineCode
,ServiceLine
 ,[Occupancy]
,replace(replace(replace(replace(Limit,'-',0),'None',0),',',''),'No Coverage',0)
,replace(replace(replace(replace(UMCoverage,'-',0),'None',0),',',''),'No Coverage',0)
,replace(replace(replace(replace(ULCoverage,'-',0),'None',0),',',''),'No Coverage',0)
,replace(replace(replace(replace(DirectorsOfficersCoverage,'-',0),'None',0),',',''),'No Coverage',0)
,replace(replace(replace(replace(EmployeeCov,'-',0),'None',0),',',''),'No Coverage',0)
, CASE  WHEN LuxPropertyid IS NULL
		      THEN 
			  CAST( DENSE_RANK() OVER( PARTITION BY TransactionID ORDER BY RiskAddress,TransactionID) AS  VARCHAR(10)) 
			  ELSE 
	    		CAST( DENSE_RANK() OVER( PARTITION BY TransactionID ORDER BY RiskAddress,TransactionID) AS  VARCHAR(10)) +'_' +
				CAST( DENSE_RANK() OVER( PARTITION BY RiskAddress,TransactionID  ORDER BY LuxPropertyid,RiskAddress,TransactionID) AS  VARCHAR(10)) 
			END	as GenericInstanceNumber
,[ConstructionFlag] 
,[SLATransaction]  
,PolicyTerm
,[Inserted_Date]
,[Row_Status]
,[Error_Message]
,[Proccessed_Flag]
from 
(
select
[FileId]
,[FileName]
,[TransactionId]
,[HouseType]
,[StateCode]
,[Dwelling]
,OtherPermanentstruc
,[Contents]
,[LossOfUse]
,[PersonalLiability]
,[Medical]
,[SumpPumpSewersDrains]
,[ResidenceType]
,[Tiv]
,[HurricaneDeductible]
,[AopDeductible]
,[HomeSystemsLimit]
,[CyberLimit]
,[LiabExtension]
,[HspIncl]
,[CoverageCode]
,[TerritoryCode]
,[RoofShape]
,[ConstructionType]
,OpeningProtection
,SublineCode
,ServiceLine
 ,[Occupancy]
,PolicyTerm
,Limit
,UMCoverage
,ULCoverage 
,DirectorsOfficersCoverage
,EmployeeCov
,[ConstructionFlag]
,[SLATransaction]  
,[Inserted_Date]
,RiskAddress as RiskAddress
,NULL as LuxPropertyid
,'Processed' as [Row_Status]
,[Error_Message]
,[Proccessed_Flag]
from [Vault].[ThinFileStag]
where fileid=@FileID
) a 




END