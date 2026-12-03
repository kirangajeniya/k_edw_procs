
CREATE VIEW [dbo].[LOOKUP_ASSURED_CLIENT_GROUPING_MDS]
AS
SELECT  asr.[Code] AS Assured_Code
	   ,asr.[Assured Client_Name]
	   ,asr.[Domestic Parent_Name]
	   ,asr.[Global Parent_Name]
	   ,asr.[Project Related Party_Name]
	   ,asr.[Client Group Reporting Name]
	   ,asr.[Status_Name]
	   ,asr.[Reason to Exclude_Name]
	   ,asr.[Start Date]
	   ,asr.[Change Description]
	   ,cg.[Name] AS [Client Group Name]
	   ,cg.[External ID]
	   ,cg.[City]
	   ,cg.[State_Name]
	   ,cg.Country_Name
	   ,cg.Region_Name
	   ,cg.[NAIC Industry Code]
	   ,cg.[Organization Type_Name]
	   ,cg.[Market Cap USD]
	   ,cg.[Annual Revenue USD]
	   ,cg.[Employee Count]
	   ,cg.[Assets USD]
	   ,cg.Website
	   ,cg.[Year Founded]
	   ,cg.[D&B Payment Score_Name]
	   ,cg.[External Data Source]
	   ,cg.[Extraction Date]
	   ,cg.Comments
FROM mds.mdm.Assured asr
LEFT JOIN mds.mdm.Client_Group cg ON asr.[Assured Client_Code] = cg.[Code] AND cg.[ValidationStatus] = 'Validation Succeeded'
WHERE asr.[ValidationStatus] = 'Validation Succeeded' 
 

