import { LightningElement, api, wire, track } from 'lwc';
import BioData from '@salesforce/apex/BioData.BioData';
import {refreshApex} from '@salesforce/apex';

const columns = [
  { label: 'Top Parent', fieldName: 'top_parent' },
  { label: 'Donor Id', fieldName: 'donorId' },
  { label: 'Email', fieldName: 'email' },
  { label: 'Primary Constituent', fieldName: 'Name' },
  { label: 'Salutation', fieldName: 'salutation' },
  { label: 'Is Deceased', fieldName: 'isDeceased' },
  { label: 'Spouse Name', fieldName: 'SpouseName' },
  { label: 'Class Year', fieldName: 'PreferredClassYear' },
  { label: 'Major', fieldName: 'PreferredMajor' },
  { label: 'Total Report Amount', fieldName: 'total' },// show formatted currency
  { label: 'Address Line 1', fieldName: 'PreferredAddressLine1' },
  { label: 'Address Line 2', fieldName: 'PreferredAddressLine2' },
  { label: 'City', fieldName: 'PreferredAddressCity' },
  { label: 'State', fieldName: 'PreferredAddressState' },
  { label: 'Zip', fieldName: 'PreferredAddressPostalCode' }
  //{ label: 'Phone', fieldName: 'PreferredPhone' }
];

export default class TDFilteringTable extends LightningElement {
  @api results;
  @api metadata;
  @api selection;
  @api setSelection;
  @api selectMode;
  @api getState;
  @api setState;
  @api refresh;
  //Begin filters
  @api limit = 100;
  @api unit = [];
  @api dept = [];
  @api agency = [];
  @api f_year = [];
  @api dead = false;
  @api planned;

  @track columns = columns;
  @track outputData = [];
  @track error;
  wiredDataResults;

  @wire(BioData, { max_lim: '$limit', units: '$unit', depts: '$dept', agencies: '$agency', fiscals: '$f_year' })
  wiredData(result) {
    this.wiredDataResults = result;
    const {error, data} = result;
    if (data){
      console.log('Query results:', data);
      this.outputData = data;
      this.error = undefined;
    }else if(error){
      console.log('Error in querying data', error);
      this.error = error;
      this.outputData = undefined;
    }
  }

  @api stateChangedCallback(prevState, newState) {
    try{
      console.log('prevState:', prevState);
      console.log('newState:', newState);
      //console.log('row 1 should be', this.outputdata[0]);
      console.log('limit:', newState.state.steps.input_1.values[0][0]);
      console.log('Unit Filters:', newState.state.steps.Report_Academic_Org_1.values);
      console.log("Dept Filters:", newState.state.steps.aca_org_Name_1.values);
      console.log('Agency Filters:', newState.state.steps.designation_cAgency__1.values);
      console.log('Fiscal Filters:', newState.state.steps.Fiscal_Year_1.values);
      console.log('Deceased Value:', newState.state.steps.Contact_ucinn_ascend_1.values[0]);
      console.log('Has Planned Filter', newState.state.steps.Bio_Heritage_A_M_Leg_1.values[0]);

      this.limit = newState.state.steps.input_1.values[0][0];
      this.unit = newState.state.steps.Report_Academic_Org_1.values;
      this.dept = newState.state.steps.aca_org_Name_1.values;
      this.agency = newState.state.steps.designation_cAgency__1.values;
      this.f_year = newState.state.steps.Fiscal_Year_1.values;
      this.dead = newState.state.steps.Contact_ucinn_ascend_1.values[0];
      this.planned = newState.state.steps.Bio_Heritage_A_M_Leg_1.values[0];
      refreshApex(this.wiredDataResults);

    }catch (err){
      console.log("How did you fail print statments?");
      console.log("Error:", err.message);
      console.log('Stack trace:', err.stack);
      
    }


  }

  async refresh() {
    await refreshApex(this.wiredDataResults);
    console.log('Through refresh() async func');
  }
}
