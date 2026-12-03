

CREATE VIEW [lkp].[UNDERWRITER]
AS

select 
[Name] as FULL_NAME,
[Forename] as FORENAME,
[Surname] as SURNAME,
[Office_Name] as OFFICE_NAME,
[Date of Departure] as DATE_OF_DEPARTURE
from 
mds.mdm.underwriter
where 
validationstatus='Validation Succeeded' 
