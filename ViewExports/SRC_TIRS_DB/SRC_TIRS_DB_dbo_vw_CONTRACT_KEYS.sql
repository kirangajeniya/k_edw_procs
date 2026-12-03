create view [dbo].[vw_CONTRACT_KEYS] as 
select dbo.trty_master.trty_key,dbo.trty_master.trty_no, dbo.trty_master.und_yr, dbo.trty_master.trty_nm
from dbo.trty_master

