// INSTRUCTIONS:
//    This procedures are used to manage EDC spin-ARPES measurements of LOREA beamline at ALBA
//    In an s-ARPES EDC multiple files are generated, each one contains the data of the different spin components
//    measured at one kinetik energy of the electrons.
//
// 1 - FIRST
//         Load all the files using the function:
// 		load_multiple_krx_spin(start_num,end_num,flag,image_name)
//         contained in "load_krx_deflector_map_adding_name.ipf"
//             IMPORTANT: [image_name] MUST end in "_"
//          EXAMPLE:
//              input:      load_multiple_krx_spin(1,10,0, "example_name_")
//		output:   end up with 10 files: "example_name_1" ,  "example_name_2" , ... ,  "example_name_10"
//
// 2- SECOND
//        Now we have to merge all the files into one 3D wave of Igor Pro
//          it will generate a 3D wave with the data of all spin components at all the different energies measured in the EDC
//          the cube generated is similar to the one generated for the "*.krx" data
//            spinARPES_EDC_merge(n_spin,n_files,name_wave)
//        
//  3 - THIRD
//         Now we have to split the data for each energy component (+X, -X, +Y ...)
//		split_component(cube, component, spin_index)



// Merge the different files of an s-ARPES EDC (each one at one angle and one Kinetic Energy)
//   wave_name is the name of all the sARPES files up to the last "_" before the number of the file
function spinARPES_EDC_merge(n_spin,n_files,name_wave) 
        variable n_spin, n_files //n_spin is the number of spin components measured; 
                                 //n_files is the number of merging files (the number of regions, 
                                 //each of which is at a fixed kinetic energy)
        string name_wave
        
        string cube_merged
        cube_merged = name_wave + "_merged"
        make/O/N=(n_spin,n_files) $cube_merged 

        wave local = $cube_merged
        wave temp
        
        variable repeat_times  //sometimes the D_Y repeats 3 times
        repeat_times = Dimsize($(name_wave + "_" + num2str(0)),1) /n_spin
        print Dimsize($(name_wave + "_" + num2str(0)),1)
        print repeat_times
        

        variable i,j
        if(repeat_times == 1)
          for(i=0;i<n_spin;i+=1)
             for(j=0;j<n_files;j+=1)
                duplicate/O $(name_wave + "_" + num2str(j)) temp
                local[i][j] = temp[0][i][0]
             endfor
          endfor
        elseif(repeat_times ==3)
             for(i=0;i<n_spin;i+=1)
                for(j=0;j<n_files;j+=1)
                   duplicate/O $(name_wave + "_" + num2str(j)) temp
                   local[i][j] = temp[0][i][0] +temp[0][i+6][0]+temp[0][i+12][0] //sometimes the D_Y repeats 3 times
                endfor
             endfor
        endif
        

End


// INSTRUCTIONS:
// 	This function split the 3D wave created with the previous function into the different spin components (+X,-X,...)
// [cube] is the wave name of the 3D wave generated with the previous functions (it contaisn the data for all energies and all spins)
// [component] name of the wave that will be generated with the data of only one spin component
// [spin_index]  spin component selected to extract: 0=1st, 1=2nd ...
Function split_component(cube, component, spin_index)
         wave cube
         string component
         variable spin_index
         
         
         make/O/N=(Dimsize(cube,1)) $component
         wave local=$component
         local = cube[spin_index][p]
End
         
Function energy_scale(initial_energy, step, points)
         variable initial_energy, step, points
         
         wave kinetic_energy
         make/O/N=(points) kinetic_energy
         
         variable i
         for (i=0;i<points;i+=1)
             kinetic_energy[i] = initial_energy + step*i
         endfor
End


         